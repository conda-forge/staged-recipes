import qualified Data.ByteArray as BA
import Data.ByteArray.Encoding (Base (Base16), convertFromBase, convertToBase)
import qualified Data.ByteString as BS
import qualified Data.ByteString.Char8 as B8
import System.Exit (exitFailure)

main :: IO ()
main = do
  let input = B8.pack "hello"
      hex = convertToBase Base16 input :: BS.ByteString
      back = convertFromBase Base16 hex :: Either String BS.ByteString
      checks =
        [ ("hex", hex == B8.pack "68656c6c6f")
        , ("roundtrip", back == Right input)
        , ("length", BA.length input == 5)
        ]
  mapM_ (\(n, ok) -> putStrLn (n ++ "=" ++ show ok)) checks
  if all snd checks then putStrLn "ok" else exitFailure
