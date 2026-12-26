import System.Exit (exitFailure)
import System.OsString (decodeUtf, encodeUtf)

main :: IO ()
main = do
  os <- encodeUtf "hello"
  back <- decodeUtf os
  putStrLn ("roundtrip=" ++ back)
  if back == "hello" then putStrLn "ok" else exitFailure
