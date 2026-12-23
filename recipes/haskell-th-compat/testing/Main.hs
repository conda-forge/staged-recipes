{-# LANGUAGE TemplateHaskell #-}
module Main (main) where

import Language.Haskell.TH (litE, stringL)
import Language.Haskell.TH.Syntax.Compat

-- every value below is computed by a splice, i.e. while ghc runs the
-- th-compat code inside its interpreter at compile time

answer :: Int
answer = $$(liftTypedQuote (6 * 7 :: Int))

greeting :: String
greeting = $$(unsafeCodeCoerce (litE (stringL "th-compat-ok")))

bound :: Int
bound = $$(bindCode (pure (5 :: Int)) (\n -> liftTypedQuote (n * 3)))

main :: IO ()
main = do
  putStrLn ("answer=" ++ show answer)
  putStrLn ("greeting=" ++ greeting)
  putStrLn ("bound=" ++ show bound)
