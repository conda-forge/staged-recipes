"""Build, search, save and load a small IVF index."""

import tempfile
from pathlib import Path

import numpy as np
from rabitqlib import IvfIndex

data = np.random.default_rng(42).normal(size=(1000, 64)).astype(np.float32)
queries = data[:20]

index = IvfIndex(64, 8, metric="l2", seed=7)
index.add(data, num_threads=2)
assert len(index) == len(data)

ids, distances = index.search(queries, k=5, nprobe=8)
assert ids.shape == distances.shape == (20, 5)
# Every query is a stored vector, so its nearest neighbor is itself.
np.testing.assert_array_equal(ids[:, 0], np.arange(20))

with tempfile.TemporaryDirectory() as directory:
    path = Path(directory) / "ivf.index"
    index.save(path)
    loaded = IvfIndex.load(path)

loaded_ids, loaded_distances = loaded.search(queries, k=5, nprobe=8)
np.testing.assert_array_equal(loaded_ids, ids)
np.testing.assert_array_equal(loaded_distances, distances)
