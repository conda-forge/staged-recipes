import Data.List.Split (chunksOf, splitOn)
import System.Exit (exitFailure)

main :: IO ()
main = do
  let checks =
        [ ("splitOn", splitOn "," "a,b,,c" == ["a", "b", "", "c"])
        , ("chunksOf", chunksOf 2 [1 .. 5 :: Int] == [[1, 2], [3, 4], [5]])
        ]
  mapM_ (\(n, ok) -> putStrLn (n ++ "=" ++ show ok)) checks
  if all snd checks then putStrLn "ok" else exitFailure
