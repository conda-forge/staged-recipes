{-# LANGUAGE PackageImports #-}
import System.Exit (exitFailure)
import "os-string" System.OsString (decodeUtf, encodeUtf)

main :: IO ()
main = do
  os <- encodeUtf "hello"
  back <- decodeUtf os
  putStrLn ("roundtrip=" ++ back)
  if back == "hello" then putStrLn "ok" else exitFailure
