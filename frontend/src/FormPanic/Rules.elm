module FormPanic.Rules exposing (accepted, configGenerator, rules)

import FormPanic.Types exposing (Config, CopiesRule(..), Model, NameRule(..), Rule)
import Random


{-| Roll a fresh rule set. Every parameter is randomized, including whether the
checkboxes must be ticked or deliberately left empty.
-}
configGenerator : Random.Generator Config
configGenerator =
    let
        andMap =
            Random.map2 (|>)

        bool =
            Random.uniform True [ False ]
    in
    Random.constant Config
        |> andMap nameRuleGenerator
        |> andMap (Random.uniform ".dev" [ ".io", ".jp", ".com", ".net", ".xyz" ])
        |> andMap bool
        |> andMap (Random.int 1 4)
        |> andMap windowOrderGenerator
        |> andMap copiesRuleGenerator
        |> andMap (Random.int 2 6)
        |> andMap bool
        |> andMap bool
        |> andMap bool


nameRuleGenerator : Random.Generator NameRule
nameRuleGenerator =
    Random.uniform (NameMin 3)
        [ NameMin 4
        , NameMin 6
        , NameMin 8
        , NameFullWidthOnly
        , NameRequiresSpace
        ]


copiesRuleGenerator : Random.Generator CopiesRule
copiesRuleGenerator =
    Random.uniform CopiesExact
        [ CopiesExact
        , CopiesEven
        ]


windowOrderGenerator : Random.Generator (List Int)
windowOrderGenerator =
    Random.uniform [ 1, 2, 3, 4 ]
        [ [ 2, 4, 1, 3 ]
        , [ 3, 1, 4, 2 ]
        , [ 4, 2, 3, 1 ]
        , [ 1, 3, 2, 4 ]
        , [ 4, 3, 2, 1 ]
        ]


rules : Model -> List Rule
rules model =
    let
        cfg =
            model.config

        name =
            String.trim model.fullName

        email =
            String.trim (String.toLower model.email)

        choose want yes no =
            if want then
                yes

            else
                no
    in
    [ nameRule cfg.nameRule name
    , { title = "メール"
      , hint = emailHint cfg.emailTld cfg.emailNoPlus
      , passed = validEmail cfg.emailTld cfg.emailNoPlus email
      }
    , { title = "窓口"
      , hint = String.fromInt cfg.windowOpen ++ "番窓口だけが開いています"
      , passed = model.window == ("window-" ++ String.fromInt cfg.windowOpen)
      }
    , copiesRule cfg.copiesRule cfg.copiesTarget model.copies
    , { title = "利用規約"
      , hint = choose cfg.termsWanted "同意する" "同意しない"
      , passed = model.terms == cfg.termsWanted
      }
    , { title = "お知らせメール"
      , hint = choose cfg.mailWanted "受け取る" "受け取らない"
      , passed = model.mail == cfg.mailWanted
      }
    , { title = "アンケート"
      , hint = choose cfg.surveyWanted "協力する" "協力しない"
      , passed = model.survey == cfg.surveyWanted
      }
    ]


accepted : Model -> Bool
accepted model =
    List.all .passed (rules model)


nameRule : NameRule -> String -> Rule
nameRule rule name =
    case rule of
        NameMin minimum ->
            { title = "氏名"
            , hint = String.fromInt minimum ++ "文字以上"
            , passed = String.length name >= minimum
            }

        NameFullWidthOnly ->
            { title = "氏名"
            , hint = "全角文字のみ"
            , passed = name /= "" && allVisibleChars fullWidth name
            }

        NameRequiresSpace ->
            { title = "氏名"
            , hint = "姓と名の間にスペース必須"
            , passed = String.contains " " name || String.contains "\u{3000}" name
            }


emailHint : String -> Bool -> String
emailHint tld noPlus =
    if noPlus then
        "@ を含み " ++ tld ++ " で終わり、+ を含めない"

    else
        "@ を含み " ++ tld ++ " で終わる"


validEmail : String -> Bool -> String -> Bool
validEmail tld noPlus email =
    String.contains "@" email
        && String.endsWith tld email
        && (not noPlus || not (String.contains "+" email))


copiesRule : CopiesRule -> Int -> Int -> Rule
copiesRule rule target copies =
    case rule of
        CopiesExact ->
            { title = "申請部数"
            , hint = String.fromInt target ++ " 部ちょうどにする"
            , passed = copies == target
            }

        CopiesEven ->
            { title = "申請部数"
            , hint = "偶数にする"
            , passed = modBy 2 copies == 0 && copies > 0
            }


allVisibleChars : (Char -> Bool) -> String -> Bool
allVisibleChars predicate value =
    value
        |> String.toList
        |> List.filter (\char -> char /= ' ' && char /= '\u{3000}')
        |> List.all predicate


fullWidth : Char -> Bool
fullWidth char =
    Char.toCode char > 255
