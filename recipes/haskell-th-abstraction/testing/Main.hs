{-# LANGUAGE TemplateHaskell #-}
import Language.Haskell.TH
import Language.Haskell.TH.Datatype

data Shape = Circle Double | Rect Double Double | Unit

-- barrier: makes Shape visible to reify in the splices below
return []

-- evaluated by the compiler's TH interpreter at compile time
conNames :: [String]
conNames = $(do
  info <- reifyDatatype ''Shape
  listE [stringE (nameBase (constructorName c)) | c <- datatypeCons info])

conArities :: [Int]
conArities = $(do
  info <- reifyDatatype ''Shape
  listE [litE (integerL (fromIntegral (length (constructorFields c)))) | c <- datatypeCons info])

main :: IO ()
main = do
  putStrLn ("cons: " ++ unwords conNames)
  putStrLn ("arities: " ++ unwords (map show conArities))
