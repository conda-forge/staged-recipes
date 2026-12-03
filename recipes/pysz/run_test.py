"""Round trip through SZ3 with an absolute error bound, checked against the original."""

import numpy as np
import pysz

data = np.random.rand(8, 8, 128).astype(np.float32)

config = pysz.szConfig()
config.errorBoundMode = pysz.szErrorBoundMode.ABS
config.absErrorBound = 1e-3

compressed, ratio = pysz.sz.compress(data, config)
decompressed, _ = pysz.sz.decompress(compressed, np.float32, data.shape)

max_error = float(np.abs(data - decompressed).max())
print("ratio", ratio, "max error", max_error)
assert max_error <= 1e-3, max_error  # a NaN error fails too
