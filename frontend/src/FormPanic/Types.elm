module FormPanic.Types exposing
    ( BestScore
    , BestScores
    , Config
    , CopiesRule(..)
    , Feedback(..)
    , Flags
    , GameMode(..)
    , Model
    , Msg(..)
    , NameRule(..)
    , Rule
    , Screen(..)
    , currentFace
    , defaultConfig
    , initialModel
    , isTimedMode
    , modeKey
    , modeLabel
    , modeTimeLimit
    , score
    )


type alias Flags =
    { demoMode : Bool
    , today : String
    , seed : Maybe Int
    , bestScores : BestScores
    }


type GameMode
    = Classic
    | DailyChallenge
    | HardMode
    | EndlessMode
    | SpeedrunMode
    | ZombieMode


type Screen
    = Ready
    | Playing
    | Won
    | Lost


type Feedback
    = Neutral
    | Success
    | Warning
    | Danger


type NameRule
    = NameMin Int
    | NameFullWidthOnly
    | NameRequiresSpace


type CopiesRule
    = CopiesExact
    | CopiesEven


type alias BestScore =
    { mode : String
    , score : Int
    , secondsLeft : Int
    , elapsed : Int
    , formsCleared : Int
    , dodges : Int
    , misclicks : Int
    , date : String
    }


type alias BestScores =
    { classic : Maybe BestScore
    , daily : Maybe BestScore
    , hard : Maybe BestScore
    , endless : Maybe BestScore
    , speedrun : Maybe BestScore
    , zombie : Maybe BestScore
    }


{-| The randomized rule set for a single round. Generated fresh every game so
no two rounds ask for exactly the same thing.
-}
type alias Config =
    { nameRule : NameRule
    , emailTld : String
    , emailNoPlus : Bool
    , windowOpen : Int
    , windowOrder : List Int
    , copiesRule : CopiesRule
    , copiesTarget : Int
    , termsWanted : Bool
    , mailWanted : Bool
    , surveyWanted : Bool
    }


type alias Model =
    { screen : Screen
    , mode : GameMode
    , secondsLeft : Int
    , elapsed : Int
    , flip : Int
    , config : Config
    , today : String
    , dailySeed : Int
    , bestScores : BestScores
    , demoMode : Bool
    , fullName : String
    , email : String
    , window : String
    , terms : Bool
    , mail : Bool
    , survey : Bool
    , copies : Int
    , formsCleared : Int
    , dodges : Int
    , misclicks : Int
    , hardRuleShifted : Bool
    , message : String
    , feedback : Feedback
    , feedbackTick : Int
    }


type Msg
    = Start
    | SelectMode GameMode
    | GotConfig Config
    | GotNextConfig Config
    | Restart
    | Tick
    | Flip
    | ZombiePulse
    | GotZombieField Int
    | FullNameChanged String
    | EmailChanged String
    | WindowChanged String
    | ToggleTerms Bool
    | ToggleMail Bool
    | ToggleSurvey Bool
    | AdjustCopies Int
    | ButtonDodged
    | Submit


type alias Rule =
    { title : String
    , hint : String
    , passed : Bool
    }


timeLimit : Int
timeLimit =
    60


modeTimeLimit : GameMode -> Int
modeTimeLimit mode =
    case mode of
        HardMode ->
            45

        EndlessMode ->
            45

        SpeedrunMode ->
            0

        _ ->
            timeLimit


isTimedMode : GameMode -> Bool
isTimedMode mode =
    mode /= SpeedrunMode


{-| What the Accept button shows right now. It cycles on a fixed interval, and
only the "ACCEPT" face actually submits the form.
-}
currentFace : Int -> String
currentFace flip =
    case modBy 4 flip of
        0 ->
            "ACCEPT"

        2 ->
            "ACCEPT"

        1 ->
            "DENY"

        _ ->
            "REJECT"


defaultConfig : Config
defaultConfig =
    { nameRule = NameMin 3
    , emailTld = ".dev"
    , emailNoPlus = False
    , windowOpen = 3
    , windowOrder = [ 1, 2, 3, 4 ]
    , copiesRule = CopiesExact
    , copiesTarget = 3
    , termsWanted = True
    , mailWanted = False
    , surveyWanted = True
    }


emptyBestScores : BestScores
emptyBestScores =
    { classic = Nothing
    , daily = Nothing
    , hard = Nothing
    , endless = Nothing
    , speedrun = Nothing
    , zombie = Nothing
    }


initialModel : Model
initialModel =
    { screen = Ready
    , mode = Classic
    , secondsLeft = timeLimit
    , elapsed = 0
    , flip = 0
    , config = defaultConfig
    , today = ""
    , dailySeed = 0
    , bestScores = emptyBestScores
    , demoMode = False
    , fullName = ""
    , email = ""
    , window = "none"
    , terms = False
    , mail = False
    , survey = False
    , copies = 1
    , formsCleared = 0
    , dodges = 0
    , misclicks = 0
    , hardRuleShifted = False
    , message = "60秒以内に、受付フォームをなんとか受理させてください。"
    , feedback = Neutral
    , feedbackTick = 0
    }


modeKey : GameMode -> String
modeKey mode =
    case mode of
        Classic ->
            "classic"

        DailyChallenge ->
            "daily"

        HardMode ->
            "hard"

        EndlessMode ->
            "endless"

        SpeedrunMode ->
            "speedrun"

        ZombieMode ->
            "zombie"


modeLabel : GameMode -> String
modeLabel mode =
    case mode of
        Classic ->
            "Classic"

        DailyChallenge ->
            "Daily"

        HardMode ->
            "Hard"

        EndlessMode ->
            "Endless"

        SpeedrunMode ->
            "Speedrun"

        ZombieMode ->
            "Zombie"


score : Model -> Int
score model =
    let
        cleared =
            if model.screen == Won && model.formsCleared == 0 then
                1

            else
                model.formsCleared

        base =
            case model.mode of
                Classic ->
                    1000 + (model.secondsLeft * 75)

                DailyChallenge ->
                    1200 + (model.secondsLeft * 80)

                HardMode ->
                    1500 + (model.secondsLeft * 90)

                EndlessMode ->
                    (cleared * 1200) + (model.secondsLeft * 20)

                SpeedrunMode ->
                    5000 - (model.elapsed * 25)

                ZombieMode ->
                    1300 + (model.secondsLeft * 75)

        penalties =
            (model.misclicks * 160) + (model.dodges * 8)
    in
    max 0 (base - penalties)
