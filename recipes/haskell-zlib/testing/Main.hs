import qualified Codec.Compression.GZip as GZ
import qualified Data.ByteString.Lazy.Char8 as BL
main :: IO ()
main = do
  let s = BL.pack (concat (replicate 1000 "hello conda-forge "))
      c = GZ.compress s
  if GZ.decompress c == s && BL.length c < BL.length s
    then putStrLn "roundtrip ok"
    else error "roundtrip failed"
