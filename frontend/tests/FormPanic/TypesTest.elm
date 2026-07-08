module FormPanic.TypesTest exposing (suite)

import Expect
import FormPanic.Types exposing (currentFace, initialModel, score)
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "FormPanic.Types"
        [ test "currentFace cycles every four flips" <|
            \_ ->
                List.map currentFace [ 0, 1, 2, 3, 4, 5 ]
                    |> Expect.equal [ "ACCEPT", "DENY", "ACCEPT", "REJECT", "ACCEPT", "DENY" ]
        , test "score rewards remaining time and penalizes mistakes" <|
            \_ ->
                score { initialModel | secondsLeft = 20, misclicks = 2, dodges = 5 }
                    |> Expect.equal 2140
        , test "score never goes negative" <|
            \_ ->
                score { initialModel | secondsLeft = 0, misclicks = 99, dodges = 99 }
                    |> Expect.equal 0
        ]
