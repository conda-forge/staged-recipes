import Control.Concurrent (threadDelay)
import Control.Concurrent.Async (async, concurrently, race, waitBoth)
import System.Exit (exitFailure)

main :: IO ()
main = do
  (a, b) <- concurrently (return (1 :: Int)) (return "x")
  x <- async (return (3 :: Int))
  y <- async (return (4 :: Int))
  (c, d) <- waitBoth x y
  r <- race (threadDelay 5000000) (return 'z')
  let checks =
        [ ("concurrently", (a, b) == (1, "x"))
        , ("waitBoth", (c, d) == (3, 4))
        , ("race", r == Right 'z')
        ]
  mapM_ (\(n, ok) -> putStrLn (n ++ "=" ++ show ok)) checks
  if all snd checks then putStrLn "ok" else exitFailure
