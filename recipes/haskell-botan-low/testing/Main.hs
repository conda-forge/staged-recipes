{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import qualified Data.ByteString as B
import Numeric (showHex)
import System.Exit (exitFailure)

import Botan.Low.Hash

hex :: B.ByteString -> String
hex = concatMap byte . B.unpack
  where
    byte w = let s = showHex w "" in if length s < 2 then '0' : s else s

main :: IO ()
main = do
  h <- hashInit "SHA-256"
  hashUpdate h "abc"
  d <- hashFinal h
  let got = hex d
  putStrLn got
  if got == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    then putStrLn "ok"
    else exitFailure
