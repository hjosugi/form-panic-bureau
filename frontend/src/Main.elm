port module Main exposing (main)

import Browser
import FormPanic.Rules exposing (accepted, configGenerator)
import FormPanic.Types exposing (BestScore, BestScores, Config, Feedback(..), Flags, GameMode(..), Model, Msg(..), Screen(..), currentFace, initialModel, isTimedMode, modeKey, modeTimeLimit, score)
import FormPanic.View exposing (view)
import Random
import Time


port storeBestScore : BestScore -> Cmd msg


main : Program Flags Model Msg
main =
    Browser.element
        { init = init
        , update = update
        , subscriptions = subscriptions
        , view = view
        }


init : Flags -> ( Model, Cmd Msg )
init flags =
    let
        selectedMode =
            case flags.seed of
                Just _ ->
                    DailyChallenge

                Nothing ->
                    Classic

        dailySeed =
            Maybe.withDefault (seedFromDate flags.today) flags.seed

        ready =
            { initialModel
                | mode = selectedMode
                , today = flags.today
                , dailySeed = dailySeed
                , bestScores = flags.bestScores
                , demoMode = flags.demoMode
                , message = readyMessage selectedMode
            }
    in
    if flags.demoMode then
        ( withMessage Neutral "デモモードです。固定フォームで受付を開始しました。" (startRound initialModel.config ready)
        , Cmd.none
        )

    else
        ( ready, Cmd.none )


subscriptions : Model -> Sub Msg
subscriptions model =
    case model.screen of
        Playing ->
            let
                zombieEvents =
                    if model.mode == ZombieMode then
                        [ Time.every 5000 (\_ -> ZombiePulse) ]

                    else
                        []
            in
            Sub.batch
                ([ Time.every 1000 (\_ -> Tick)
                 , Time.every (flipInterval model.mode) (\_ -> Flip)
                 ]
                    ++ zombieEvents
                )

        _ ->
            Sub.none


flipInterval : GameMode -> Float
flipInterval mode =
    case mode of
        HardMode ->
            560

        SpeedrunMode ->
            700

        _ ->
            850


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        SelectMode mode ->
            if model.screen == Ready then
                ( withMessage Neutral (readyMessage mode) { model | mode = mode }, Cmd.none )

            else
                ( model, Cmd.none )

        Start ->
            case model.mode of
                DailyChallenge ->
                    let
                        ( config, _ ) =
                            Random.step configGenerator (Random.initialSeed model.dailySeed)
                    in
                    ( startRound config model, Cmd.none )

                _ ->
                    ( withMessage Neutral "受付番号を発行しています..." model
                    , Random.generate GotConfig configGenerator
                    )

        GotConfig config ->
            ( startRound config model, Cmd.none )

        GotNextConfig config ->
            ( withMessage Success
                "次のフォームが来ました。受付時間に +15 秒されました。"
                { model | config = config }
            , Cmd.none
            )

        Restart ->
            ( readyModel model, Cmd.none )

        Tick ->
            tick model

        Flip ->
            ( { model | flip = model.flip + 1 }, Cmd.none )

        ZombiePulse ->
            if model.screen == Playing && model.mode == ZombieMode then
                ( model, Random.generate GotZombieField (Random.int 0 6) )

            else
                ( model, Cmd.none )

        GotZombieField index ->
            if model.screen == Playing && model.mode == ZombieMode then
                ( resetZombieField index model, Cmd.none )

            else
                ( model, Cmd.none )

        FullNameChanged value ->
            ( { model | fullName = value }, Cmd.none )

        EmailChanged value ->
            ( { model | email = value }, Cmd.none )

        WindowChanged value ->
            ( { model | window = value }, Cmd.none )

        ToggleTerms checked ->
            ( { model | terms = checked }, Cmd.none )

        ToggleMail checked ->
            ( { model | mail = checked }, Cmd.none )

        ToggleSurvey checked ->
            ( { model | survey = checked }, Cmd.none )

        AdjustCopies delta ->
            ( { model | copies = clamp 0 9 (model.copies + delta) }, Cmd.none )

        ButtonDodged ->
            dodgeButton model

        Submit ->
            submit model


startRound : Config -> Model -> Model
startRound config model =
    { initialModel
        | screen = Playing
        , mode = model.mode
        , secondsLeft = modeTimeLimit model.mode
        , config = config
        , today = model.today
        , dailySeed = model.dailySeed
        , bestScores = model.bestScores
        , demoMode = model.demoMode
        , message = startMessage model.mode
        , feedbackTick = model.feedbackTick + 1
    }


readyModel : Model -> Model
readyModel model =
    { initialModel
        | mode = model.mode
        , today = model.today
        , dailySeed = model.dailySeed
        , bestScores = model.bestScores
        , demoMode = model.demoMode
        , message = readyMessage model.mode
        , feedbackTick = model.feedbackTick + 1
    }


tick : Model -> ( Model, Cmd Msg )
tick model =
    if not (isTimedMode model.mode) then
        ( { model | elapsed = model.elapsed + 1 }, Cmd.none )

    else if model.secondsLeft <= 1 then
        finishLost "時間切れです。番号札は自動的に粉砕されました。"
            { model | secondsLeft = 0 }

    else
        let
            next =
                { model
                    | secondsLeft = model.secondsLeft - 1
                    , elapsed = model.elapsed + 1
                }
        in
        ( applyHardShift next, Cmd.none )


applyHardShift : Model -> Model
applyHardShift model =
    if model.mode == HardMode && not model.hardRuleShifted && model.elapsed >= 30 then
        withMessage Warning
            "窓口から緊急放送です。開いている窓口が変更されました。"
            { model
                | config = shiftHardConfig model.config
                , hardRuleShifted = True
            }

    else
        model


shiftHardConfig : Config -> Config
shiftHardConfig config =
    let
        nextWindow =
            if config.windowOpen == 4 then
                1

            else
                config.windowOpen + 1
    in
    { config
        | windowOpen = nextWindow
        , emailNoPlus = True
    }


dodgeButton : Model -> ( Model, Cmd Msg )
dodgeButton model =
    if model.screen == Playing then
        ( withMessage Warning
            "Accept ボタンが逃げました。窓口ではよくあることです。"
            { model | dodges = model.dodges + 1 }
        , Cmd.none
        )

    else
        ( model, Cmd.none )


submit : Model -> ( Model, Cmd Msg )
submit model =
    if not (accepted model) then
        ( withMessage Warning "まだ不備があります。左のチェックリストを疑ってください。" model
        , Cmd.none
        )

    else if currentFace model.flip == "ACCEPT" && model.mode == EndlessMode then
        advanceEndless model

    else if currentFace model.flip == "ACCEPT" then
        finishWon model

    else
        applyMisclickPenalty model


applyMisclickPenalty : Model -> ( Model, Cmd Msg )
applyMisclickPenalty model =
    let
        penalty =
            3

        secondsLeft =
            if isTimedMode model.mode then
                max 0 (model.secondsLeft - penalty)

            else
                model.secondsLeft

        penalized =
            { model
                | secondsLeft = secondsLeft
                , misclicks = model.misclicks + 1
            }
    in
    if isTimedMode model.mode && secondsLeft == 0 then
        finishLost (currentFace model.flip ++ " を押した罰で時間切れです。") penalized

    else
        ( withMessage Danger
            (currentFace model.flip ++ penaltyCopy model.mode)
            penalized
        , Cmd.none
        )


advanceEndless : Model -> ( Model, Cmd Msg )
advanceEndless model =
    let
        next =
            clearFormFields
                { model
                    | formsCleared = model.formsCleared + 1
                    , secondsLeft = min 99 (model.secondsLeft + 15)
                    , flip = 0
                }
    in
    ( withMessage Success "受理されました。次のフォームを処理してください。+15秒です。" next
    , Random.generate GotNextConfig configGenerator
    )


finishWon : Model -> ( Model, Cmd Msg )
finishWon model =
    let
        wonModel =
            withMessage Success
                "ACCEPTED。理不尽フォームを突破しました。"
                { model
                    | screen = Won
                    , formsCleared = max 1 model.formsCleared
                }
    in
    saveIfBest wonModel


finishLost : String -> Model -> ( Model, Cmd Msg )
finishLost message model =
    let
        lostModel =
            withMessage Danger message { model | screen = Lost, secondsLeft = 0 }
    in
    if lostModel.mode == EndlessMode && lostModel.formsCleared > 0 then
        saveIfBest lostModel

    else
        ( lostModel, Cmd.none )


saveIfBest : Model -> ( Model, Cmd Msg )
saveIfBest model =
    let
        entry =
            scoreEntry model

        previous =
            bestForMode model.mode model.bestScores
    in
    if isNewBest entry previous then
        ( { model | bestScores = storeBest model.mode entry model.bestScores }
        , storeBestScore entry
        )

    else
        ( model, Cmd.none )


scoreEntry : Model -> BestScore
scoreEntry model =
    { mode = modeKey model.mode
    , score = score model
    , secondsLeft = model.secondsLeft
    , elapsed = model.elapsed
    , formsCleared = model.formsCleared
    , dodges = model.dodges
    , misclicks = model.misclicks
    , date = model.today
    }


bestForMode : GameMode -> BestScores -> Maybe BestScore
bestForMode mode bestScores =
    case mode of
        Classic ->
            bestScores.classic

        DailyChallenge ->
            bestScores.daily

        HardMode ->
            bestScores.hard

        EndlessMode ->
            bestScores.endless

        SpeedrunMode ->
            bestScores.speedrun

        ZombieMode ->
            bestScores.zombie


storeBest : GameMode -> BestScore -> BestScores -> BestScores
storeBest mode entry bestScores =
    case mode of
        Classic ->
            { bestScores | classic = Just entry }

        DailyChallenge ->
            { bestScores | daily = Just entry }

        HardMode ->
            { bestScores | hard = Just entry }

        EndlessMode ->
            { bestScores | endless = Just entry }

        SpeedrunMode ->
            { bestScores | speedrun = Just entry }

        ZombieMode ->
            { bestScores | zombie = Just entry }


isNewBest : BestScore -> Maybe BestScore -> Bool
isNewBest entry previous =
    case previous of
        Nothing ->
            True

        Just best ->
            entry.score > best.score


penaltyCopy : GameMode -> String
penaltyCopy mode =
    if isTimedMode mode then
        " を押してしまいました。-3秒です。"

    else
        " を押してしまいました。記録にペナルティが付きます。"


clearFormFields : Model -> Model
clearFormFields model =
    { model
        | fullName = ""
        , email = ""
        , window = "none"
        , terms = False
        , mail = False
        , survey = False
        , copies = 1
        , hardRuleShifted = False
    }


resetZombieField : Int -> Model -> Model
resetZombieField index model =
    let
        reset =
            case index of
                0 ->
                    { model | fullName = "" }

                1 ->
                    { model | email = "" }

                2 ->
                    { model | window = "none" }

                3 ->
                    { model | terms = False }

                4 ->
                    { model | mail = False }

                5 ->
                    { model | survey = False }

                _ ->
                    { model | copies = 1 }
    in
    withMessage Warning "保存されていません。入力内容がひとつ巻き戻りました。" reset


withMessage : Feedback -> String -> Model -> Model
withMessage feedback message model =
    { model
        | message = message
        , feedback = feedback
        , feedbackTick = model.feedbackTick + 1
    }


readyMessage : GameMode -> String
readyMessage mode =
    case mode of
        Classic ->
            "60秒以内に、受付フォームをなんとか受理させてください。"

        DailyChallenge ->
            "今日の全員共通フォームです。同じ seed で何度でも挑戦できます。"

        HardMode ->
            "途中で窓口ルールが変わります。ボタンも少し速く逃げます。"

        EndlessMode ->
            "時間内にできるだけ多くのフォームを受理させてください。"

        SpeedrunMode ->
            "制限時間なしです。最短クリアタイムを狙ってください。"

        ZombieMode ->
            "保存されないフォームです。数秒ごとに入力が巻き戻ります。"


startMessage : GameMode -> String
startMessage mode =
    case mode of
        Classic ->
            "受付開始。今日のルールは左のチェックリストを確認してください。"

        DailyChallenge ->
            "デイリーチャレンジ開始。同じ日付と seed なら同じフォームです。"

        HardMode ->
            "ハードモード開始。30秒後に窓口から緊急放送が入ります。"

        EndlessMode ->
            "連続受付開始。1枚受理するたびに +15 秒されます。"

        SpeedrunMode ->
            "タイムアタック開始。クリアまでの秒数が記録されます。"

        ZombieMode ->
            "ゾンビフォーム開始。保存されていない入力に注意してください。"


seedFromDate : String -> Int
seedFromDate date =
    date
        |> String.toList
        |> List.foldl
            (\char total ->
                modBy 2147483647 ((total * 33) + Char.toCode char)
            )
            5381
