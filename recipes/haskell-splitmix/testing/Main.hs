import System.Random.SplitMix

main :: IO ()
main = do
  -- deterministic stream from a fixed seed
  let g0 = mkSMGen 42
      (a, g1) = nextWord64 g0
      (b, g2) = nextWord64 g1
      (c, _) = nextWord64 g2
  mapM_ print [a, b, c]
  -- seeds from the OS, runs the patched init.c entropy path
  g <- initSMGen
  putStrLn ("init: " ++ show (fst (nextWord64 g)))
