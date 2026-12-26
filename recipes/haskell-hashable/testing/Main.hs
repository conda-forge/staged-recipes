{-# LANGUAGE PackageImports #-}
import Data.Hashable
import qualified Data.Text as T
import System.Exit (exitFailure)
import "os-string" System.OsString (encodeUtf)

main :: IO ()
main = do
  os <- encodeUtf "hello"
  let checks =
        [ ("int-stable", hash (1 :: Int) == hash (1 :: Int))
        , ("string-differs", hash "a" /= hash "b")
        , ("text-differs", hash (T.pack "a") /= hash (T.pack "b"))
        , ("osstring-stable", hash os == hash os)
        ]
  mapM_ (\(n, ok) -> putStrLn (n ++ "=" ++ show ok)) checks
  if all snd checks then putStrLn "ok" else exitFailure
