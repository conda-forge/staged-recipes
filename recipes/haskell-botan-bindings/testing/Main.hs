module Main (main) where

import Foreign.C.String (withCString)
import Foreign.C.Types (CSize)
import Foreign.ForeignPtr (finalizeForeignPtr, newForeignPtr)
import Foreign.Marshal.Alloc (alloca)
import Foreign.Storable (peek)
import System.Exit (exitFailure)

import Botan.Bindings.ConstPtr (ConstPtr (..))
import Botan.Bindings.Hash

main :: IO ()
main = do
  (rc, len) <- alloca $ \pp -> alloca $ \plen -> withCString "SHA-256" $ \name -> do
    r <- botan_hash_init pp (ConstPtr name) 0
    h <- peek pp
    n <- if r == 0
           then do
             _ <- botan_hash_output_length h plen
             peek plen
           else pure (0 :: CSize)
    if r == 0
      then case h of
        MkBotanHash p -> do
          fp <- newForeignPtr botan_hash_destroy p
          finalizeForeignPtr fp
      else pure ()
    pure (r, n)
  print (rc, len)
  if rc == 0 && len == 32 then putStrLn "ok" else exitFailure
