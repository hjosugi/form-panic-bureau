module FormPanic.View exposing (view)

import FormPanic.Rules exposing (accepted, rules)
import FormPanic.Types exposing (BestScore, Feedback(..), GameMode(..), Model, Msg(..), Rule, Screen(..), currentFace, isTimedMode, modeKey, modeLabel, modeTimeLimit, score)
import Html exposing (Html, button, div, h1, h2, header, input, label, li, main_, option, p, section, select, small, span, strong, text, ul)
import Html.Attributes exposing (attribute, checked, class, classList, disabled, for, id, placeholder, selected, style, type_, value)
import Html.Events exposing (custom, on, onCheck, onClick, onInput)
import Json.Decode as Decode
import Svg exposing (circle, defs, linearGradient, path, rect, stop, svg, text_)
import Svg.Attributes as SvgAttr


view : Model -> Html Msg
view model =
    div [ classList [ ( "game-shell", True ), ( "time-danger", model.screen == Playing && isTimedMode model.mode && model.secondsLeft <= 10 ) ] ]
        [ header [ class "topbar" ]
            [ div [ class "brand" ]
                [ viewSeal
                , div []
                    [ h1 [] [ text "Form Panic" ]
                    , p [] [ text "60秒で理不尽フォームを受理させるブラウザゲーム" ]
                    , if model.demoMode then
                        span [ class "demo-badge" ] [ text "DEMO" ]

                      else
                        text ""
                    ]
                ]
            , viewTimer model
            ]
        , main_ [ class "game-board" ]
            [ section [ class "side-panel" ]
                [ viewProgress model
                , viewRules model
                ]
            , section [ class "play-panel" ]
                [ viewBanner model
                , case model.screen of
                    Ready ->
                        viewReady model

                    Playing ->
                        viewForm model

                    Won ->
                        viewResult True model

                    Lost ->
                        viewResult False model
                ]
            ]
        ]


viewSeal : Html Msg
viewSeal =
    svg [ SvgAttr.viewBox "0 0 96 96", SvgAttr.class "seal" ]
        [ defs []
            [ linearGradient [ SvgAttr.id "sealGradient", SvgAttr.x1 "0", SvgAttr.x2 "1", SvgAttr.y1 "0", SvgAttr.y2 "1" ]
                [ stop [ SvgAttr.offset "0%", SvgAttr.stopColor "#e23d62" ] []
                , stop [ SvgAttr.offset "100%", SvgAttr.stopColor "#137c8b" ] []
                ]
            ]
        , rect [ SvgAttr.x "8", SvgAttr.y "8", SvgAttr.width "80", SvgAttr.height "80", SvgAttr.rx "18", SvgAttr.fill "url(#sealGradient)" ] []
        , path [ SvgAttr.d "M25 60 L39 31 L53 60 L48 60 L44 51 L34 51 L30 60 Z M36 46 L42 46 L39 39 Z", SvgAttr.fill "#fff7e8" ] []
        , circle [ SvgAttr.cx "66", SvgAttr.cy "35", SvgAttr.r "8", SvgAttr.fill "#fff7e8" ] []
        , text_ [ SvgAttr.x "21", SvgAttr.y "75", SvgAttr.fill "#fff7e8", SvgAttr.fontSize "10", SvgAttr.fontWeight "700" ] [ Svg.text "ACCEPT?" ]
        ]


viewTimer : Model -> Html Msg
viewTimer model =
    let
        limit =
            modeTimeLimit model.mode

        pct =
            if limit <= 0 then
                100

            else
                (toFloat model.secondsLeft / toFloat limit) * 100

        timerText =
            if isTimedMode model.mode then
                String.fromInt model.secondsLeft ++ "s"

            else
                String.fromInt model.elapsed ++ "s"
    in
    div [ class "timer" ]
        [ span []
            [ text
                (if isTimedMode model.mode then
                    "TIME"

                 else
                    "ELAPSED"
                )
            ]
        , strong [ classList [ ( "danger", isTimedMode model.mode && model.secondsLeft <= 10 ) ] ] [ text timerText ]
        , div [ class "timer-track" ] [ div [ classList [ ( "timer-fill", True ), ( "danger", isTimedMode model.mode && model.secondsLeft <= 10 ) ], style "width" (String.fromFloat pct ++ "%") ] [] ]
        ]


viewProgress : Model -> Html Msg
viewProgress model =
    let
        items =
            rules model

        done =
            List.length (List.filter .passed items)

        total =
            List.length items
    in
    div [ class "card" ]
        [ h2 [] [ text "Progress" ]
        , div [ class "big-count" ] [ text (String.fromInt done ++ "/" ++ String.fromInt total) ]
        , p [] [ text ("Mode: " ++ modeLabel model.mode) ]
        , if model.mode == EndlessMode then
            p [] [ text ("Accepted: " ++ String.fromInt model.formsCleared) ]

          else
            text ""
        , viewBestScore model
        ]


viewRules : Model -> Html Msg
viewRules model =
    div [ class "card" ]
        [ h2 [] [ text "Checklist" ]
        , ul [ class "rule-list" ] (List.map viewRule (rules model))
        ]


viewRule : Rule -> Html Msg
viewRule rule =
    li [ classList [ ( "rule", True ), ( "ok", rule.passed ) ] ]
        [ span [ class "rule-dot" ]
            [ text
                (if rule.passed then
                    "OK"

                 else
                    "!"
                )
            ]
        , div []
            [ strong [] [ text rule.title ]
            , small [] [ text rule.hint ]
            ]
        ]


viewBanner : Model -> Html Msg
viewBanner model =
    div
        [ classList
            [ ( "banner", True )
            , ( feedbackClass model.feedback, True )
            , ( "pulse-a", modBy 2 model.feedbackTick == 0 )
            , ( "pulse-b", modBy 2 model.feedbackTick == 1 )
            ]
        , attribute "role" "status"
        , attribute "aria-live" "polite"
        ]
        [ strong [] [ text (screenLabel model.screen) ]
        , span [] [ text model.message ]
        ]


viewReady : Model -> Html Msg
viewReady model =
    div [ class "ready-card" ]
        [ h2 [] [ text "受付番号 404" ]
        , p [] [ text "ルールは毎回ランダムです。左のチェックリストを全部そろえて、ボタンが ACCEPT になった瞬間に押してください。ボタンは少しだけ逃げます。" ]
        , div [ class "mode-picker" ]
            [ viewModeButton Classic model.mode
            , viewModeButton DailyChallenge model.mode
            , viewModeButton HardMode model.mode
            , viewModeButton EndlessMode model.mode
            , viewModeButton SpeedrunMode model.mode
            , viewModeButton ZombieMode model.mode
            ]
        , if model.mode == DailyChallenge then
            p [ class "seed-line" ] [ text ("Share seed: ?seed=" ++ String.fromInt model.dailySeed) ]

          else
            text ""
        , button [ type_ "button", class "primary-action", onClick Start ] [ text "Start" ]
        ]


viewForm : Model -> Html Msg
viewForm model =
    div [ class "form-card" ]
        [ div [ class "form-grid" ]
            [ field "氏名"
                [ input [ type_ "text", placeholder "Yamada Taro", value model.fullName, onInput FullNameChanged ] [] ]
            , field "メール"
                [ input [ type_ "text", placeholder "you@example.dev", value model.email, onInput EmailChanged ] [] ]
            , field "窓口"
                [ select [ value model.window, onInput WindowChanged ]
                    (option [ value "none", selected (model.window == "none") ] [ text "選択してください" ]
                        :: List.map (windowOption model.window) model.config.windowOrder
                    )
                ]
            , field "申請部数"
                [ div [ class "stepper" ]
                    -- The +/- buttons are deliberately swapped.
                    [ button [ type_ "button", class "stepper-btn", onClick (AdjustCopies -1) ] [ text "＋" ]
                    , span [ class "stepper-count" ] [ text (String.fromInt model.copies ++ " 部") ]
                    , button [ type_ "button", class "stepper-btn", onClick (AdjustCopies 1) ] [ text "－" ]
                    ]
                ]
            , div [ class "checks" ]
                [ checkRow "terms" (pick model.config.termsWanted "利用規約に同意します" "利用規約に同意しません") model.terms ToggleTerms
                , checkRow "mail" (pick model.config.mailWanted "お知らせメールを受け取ります" "お知らせメールは受け取りません") model.mail ToggleMail
                , checkRow "survey" (pick model.config.surveyWanted "アンケートに協力します" "アンケートには協力しません") model.survey ToggleSurvey
                ]
            ]
        , viewActions model
        ]


viewActions : Model -> Html Msg
viewActions model =
    let
        ready =
            accepted model

        face =
            currentFace model.flip

        isAccept =
            face == "ACCEPT"
    in
    div [ class "action-zone" ]
        [ p [ class "submit-hint" ]
            [ text
                (if ready then
                    "ボタンが ACCEPT に変わった瞬間だけ受理できます。"

                 else
                    "チェックリストを全部そろえると Accept できます。"
                )
            ]
        , div [ class "action-buttons" ]
            [ button [ type_ "button", class "secondary-action", onClick Restart ] [ text "Reset" ]
            , button
                [ type_ "button"
                , classList
                    [ ( "primary-action moving-action", True )
                    , ( "ready", ready )
                    , ( "face-accept", ready && isAccept )
                    , ( "face-deny", ready && not isAccept )
                    ]
                , disabled (not ready)
                , onClick Submit
                , style "transform" (buttonTransform model)
                , on "mouseenter" (Decode.succeed ButtonDodged)
                , on "pointerenter" (Decode.succeed ButtonDodged)
                , custom "touchstart"
                    (Decode.succeed
                        { message = ButtonDodged
                        , stopPropagation = True
                        , preventDefault = True
                        }
                    )
                ]
                [ text
                    (if ready then
                        face

                     else
                        "Accept"
                    )
                ]
            ]
        ]


pick : Bool -> String -> String -> String
pick cond yes no =
    if cond then
        yes

    else
        no


field : String -> List (Html Msg) -> Html Msg
field labelText children =
    label [ class "field" ]
        (span [] [ text labelText ] :: children)


checkRow : String -> String -> Bool -> (Bool -> Msg) -> Html Msg
checkRow inputId copy current toMsg =
    label [ class "check-row", for inputId ]
        [ input [ id inputId, type_ "checkbox", checked current, onCheck toMsg ] []
        , span [] [ text copy ]
        ]


viewResult : Bool -> Model -> Html Msg
viewResult won model =
    div [ classList [ ( "result-card", True ), ( "won", won ) ] ]
        [ h2 []
            [ text
                (if won then
                    "ACCEPTED"

                 else
                    "REJECTED"
                )
            ]
        , p []
            [ text
                (if won then
                    "受理印が押されました。フォームはあなたに負けました。"

                 else
                    "時間切れです。フォームは勝ち誇っています。"
                )
            ]
        , p []
            [ text
                (resultStats model)
            ]
        , p [ class "score-line" ]
            [ text
                ("Score "
                    ++ String.fromInt (score model)
                    ++ " / Best "
                    ++ bestScoreText model
                )
            ]
        , if model.mode == DailyChallenge then
            p [ class "seed-line" ] [ text ("Daily seed " ++ String.fromInt model.dailySeed) ]

          else
            text ""
        , button [ type_ "button", class "primary-action", onClick Start ] [ text "もう一度" ]
        ]


buttonTransform : Model -> String
buttonTransform model =
    let
        distance =
            if model.mode == HardMode then
                1.45

            else
                1

        px value =
            String.fromFloat (toFloat value * distance) ++ "px"
    in
    case modBy 5 (model.elapsed + model.dodges + model.flip) of
        0 ->
            "translate(0, 0)"

        1 ->
            "translate(" ++ px -24 ++ ", " ++ px -8 ++ ")"

        2 ->
            "translate(" ++ px 30 ++ ", " ++ px 8 ++ ")"

        3 ->
            "translate(" ++ px -12 ++ ", " ++ px 24 ++ ")"

        _ ->
            "translate(" ++ px 18 ++ ", " ++ px -18 ++ ")"


screenLabel : Screen -> String
screenLabel screen =
    case screen of
        Ready ->
            "READY"

        Playing ->
            "PLAYING"

        Won ->
            "ACCEPTED"

        Lost ->
            "TIMEOUT"


viewModeButton : GameMode -> GameMode -> Html Msg
viewModeButton mode current =
    button
        [ type_ "button"
        , classList [ ( "mode-button", True ), ( "active", mode == current ) ]
        , onClick (SelectMode mode)
        ]
        [ strong [] [ text (modeLabel mode) ]
        , small [] [ text (modeCopy mode) ]
        ]


modeCopy : GameMode -> String
modeCopy mode =
    case mode of
        Classic ->
            "60s random"

        DailyChallenge ->
            "fixed today"

        HardMode ->
            "rule shift"

        EndlessMode ->
            "chain forms"

        SpeedrunMode ->
            "best time"

        ZombieMode ->
            "resets inputs"


windowOption : String -> Int -> Html Msg
windowOption current number =
    let
        optionValue =
            "window-" ++ String.fromInt number
    in
    option [ value optionValue, selected (current == optionValue) ] [ text (windowLabel number) ]


windowLabel : Int -> String
windowLabel number =
    case number of
        1 ->
            "1番: 早そう"

        2 ->
            "2番: 閉鎖中"

        3 ->
            "3番: 普通"

        _ ->
            "4番: 偉そう"


viewBestScore : Model -> Html Msg
viewBestScore model =
    p [ class "best-score" ] [ text ("Best: " ++ bestScoreText model) ]


bestScoreText : Model -> String
bestScoreText model =
    case bestForMode model of
        Nothing ->
            "-"

        Just best ->
            String.fromInt best.score ++ " pts"


bestForMode : Model -> Maybe BestScore
bestForMode model =
    case modeKey model.mode of
        "daily" ->
            model.bestScores.daily

        "hard" ->
            model.bestScores.hard

        "endless" ->
            model.bestScores.endless

        "speedrun" ->
            model.bestScores.speedrun

        "zombie" ->
            model.bestScores.zombie

        _ ->
            model.bestScores.classic


feedbackClass : Feedback -> String
feedbackClass feedback =
    case feedback of
        Neutral ->
            "feedback-neutral"

        Success ->
            "feedback-success"

        Warning ->
            "feedback-warning"

        Danger ->
            "feedback-danger"


resultStats : Model -> String
resultStats model =
    let
        timerStat =
            if isTimedMode model.mode then
                "残り " ++ String.fromInt model.secondsLeft ++ " 秒"

            else
                "経過 " ++ String.fromInt model.elapsed ++ " 秒"

        acceptedStat =
            if model.mode == EndlessMode then
                " / 受理 " ++ String.fromInt model.formsCleared ++ " 件"

            else
                ""
    in
    timerStat
        ++ acceptedStat
        ++ " / ボタン逃走 "
        ++ String.fromInt model.dodges
        ++ " 回 / 誤爆 "
        ++ String.fromInt model.misclicks
        ++ " 回"
