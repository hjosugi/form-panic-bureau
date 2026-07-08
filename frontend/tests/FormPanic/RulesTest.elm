module FormPanic.RulesTest exposing (suite)

import Expect
import FormPanic.Rules exposing (accepted, configGenerator)
import FormPanic.Types exposing (Config, CopiesRule(..), Model, NameRule(..), defaultConfig, initialModel)
import Random
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "FormPanic.Rules"
        [ test "accepts boundary name length and uppercase TLDs" <|
            \_ ->
                accepted
                    (passingModel
                        { defaultConfig
                            | nameRule = NameMin 3
                            , emailTld = ".dev"
                            , emailNoPlus = False
                        }
                        |> withName "abc"
                        |> withEmail "YOU@EXAMPLE.DEV"
                    )
                    |> Expect.equal True
        , test "full-width name rounds reject ASCII characters" <|
            \_ ->
                accepted
                    (passingModel
                        { defaultConfig | nameRule = NameFullWidthOnly }
                        |> withName "山田A"
                    )
                    |> Expect.equal False
        , test "required-space name rounds accept a surname/given-name gap" <|
            \_ ->
                accepted
                    (passingModel
                        { defaultConfig | nameRule = NameRequiresSpace }
                        |> withName "Yamada Taro"
                    )
                    |> Expect.equal True
        , test "no-plus email rounds reject plus aliases" <|
            \_ ->
                accepted
                    (passingModel
                        { defaultConfig | emailNoPlus = True }
                        |> withEmail "you+alias@example.dev"
                    )
                    |> Expect.equal False
        , test "even-copy rounds accept even counts and reject odd counts" <|
            \_ ->
                let
                    cfg =
                        { defaultConfig | copiesRule = CopiesEven, copiesTarget = 5 }
                in
                ( accepted (passingModel cfg |> withCopies 4)
                , accepted (passingModel cfg |> withCopies 5)
                )
                    |> Expect.equal ( True, False )
        , test "configGenerator stays inside supported ranges" <|
            \_ ->
                List.range 1 30
                    |> List.map generatedConfig
                    |> List.all validConfig
                    |> Expect.equal True
        ]


passingModel : Config -> Model
passingModel config =
    { initialModel
        | config = config
        , fullName = passingName config.nameRule
        , email = passingEmail config
        , window = "window-" ++ String.fromInt config.windowOpen
        , copies = passingCopies config
        , terms = config.termsWanted
        , mail = config.mailWanted
        , survey = config.surveyWanted
    }


passingName : NameRule -> String
passingName rule =
    case rule of
        NameMin minimum ->
            String.repeat minimum "A"

        NameFullWidthOnly ->
            "山田太郎"

        NameRequiresSpace ->
            "Yamada Taro"


passingEmail : Config -> String
passingEmail config =
    if config.emailNoPlus then
        "you@example" ++ config.emailTld

    else
        "you+alias@example" ++ config.emailTld


passingCopies : Config -> Int
passingCopies config =
    case config.copiesRule of
        CopiesExact ->
            config.copiesTarget

        CopiesEven ->
            4


withName : String -> Model -> Model
withName value model =
    { model | fullName = value }


withEmail : String -> Model -> Model
withEmail value model =
    { model | email = value }


withCopies : Int -> Model -> Model
withCopies value model =
    { model | copies = value }


generatedConfig : Int -> Config
generatedConfig seed =
    Random.step configGenerator (Random.initialSeed seed)
        |> Tuple.first


validConfig : Config -> Bool
validConfig config =
    validNameRule config.nameRule
        && List.member config.emailTld [ ".dev", ".io", ".jp", ".com", ".net", ".xyz" ]
        && (config.windowOpen >= 1)
        && (config.windowOpen <= 4)
        && (List.sort config.windowOrder == [ 1, 2, 3, 4 ])
        && (config.copiesTarget >= 2)
        && (config.copiesTarget <= 6)


validNameRule : NameRule -> Bool
validNameRule rule =
    case rule of
        NameMin minimum ->
            minimum >= 3 && minimum <= 8

        NameFullWidthOnly ->
            True

        NameRequiresSpace ->
            True
