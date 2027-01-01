import System.Random

main :: IO ()
main = do
  -- deterministic stream from a fixed seed
  let g0 = mkStdGen 42
      (a, g1) = uniformR (0, 1000000 :: Int) g0
      (b, g2) = uniformR (0, 1000000 :: Int) g1
      (c, _) = uniformR (0, 1000000 :: Int) g2
  mapM_ print [a, b, c]
  -- seeds from the OS
  g <- initStdGen
  putStrLn ("init: " ++ show (fst (uniformR (0, 1000000 :: Int) g)))
