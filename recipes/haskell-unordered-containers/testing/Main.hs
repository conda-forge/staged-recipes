import qualified Data.HashMap.Strict as HM
import qualified Data.HashSet as HS
import System.Exit (exitFailure)

main :: IO ()
main = do
  let m = HM.insert "b" 2 (HM.insert "a" 1 HM.empty) :: HM.HashMap String Int
      s = HS.fromList [1, 2, 3, 2, 1 :: Int]
      checks =
        [ ("lookup", HM.lookup "a" m == Just 1 && HM.lookup "z" m == Nothing)
        , ("size", HM.size m == 2)
        , ("set-member", HS.member 2 s && not (HS.member 9 s))
        , ("set-size", HS.size s == 3)
        ]
  mapM_ (\(n, ok) -> putStrLn (n ++ "=" ++ show ok)) checks
  if all snd checks then putStrLn "ok" else exitFailure
