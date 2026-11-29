import importlib.util
import os
import tempfile

import h5py
import numpy as np

ZSTD = 32015

assert importlib.util.find_spec("hdf5plugin") is None, "hdf5plugin must not be installed"
assert h5py.h5z.filter_avail(ZSTD), "zstd filter 32015 not found in the default plugin path"

# Written by upstream's h5ex_d_zstd.c: uint8 data[i] = i over (2, 512, 1024).
with h5py.File(os.path.join("ZSTD", "example", "testfiles", "h5ex_d_zstd.h5"), "r") as f:
    ref = f["DS1"][()]
expected = (np.arange(2 * 512 * 1024) % 256).astype(np.uint8).reshape(2, 512, 1024)
assert ref.dtype == np.uint8 and np.array_equal(ref, expected)

rng = np.random.default_rng(0)
ramp = np.arange(256 * 256).reshape(256, 256)
datasets = {
    "uint8": ((ramp % 7) + rng.integers(0, 2, ramp.shape)).astype(np.uint8),
    "uint16": ((ramp // 3) + rng.integers(0, 4, ramp.shape)).astype(np.uint16),
}

with tempfile.TemporaryDirectory() as tmp:
    path = os.path.join(tmp, "zstd.h5")
    for level in (1, 3, 19):
        with h5py.File(path, "w") as f:
            for name, data in datasets.items():
                f.create_dataset(
                    name, data=data, chunks=(64, 64),
                    compression=ZSTD, compression_opts=(level,),
                )
        with h5py.File(path, "r") as f:
            for name, data in datasets.items():
                dset = f[name]
                plist = dset.id.get_create_plist()
                filters = [plist.get_filter(i)[0] for i in range(plist.get_nfilters())]
                assert filters == [ZSTD], filters
                out = dset[()]
                assert out.dtype == data.dtype, (out.dtype, data.dtype)
                assert out.tobytes() == data.tobytes(), name
                stored = dset.id.get_storage_size()
                assert 0 < stored < data.nbytes, (name, level, stored, data.nbytes)
                print(f"level={level} {name}: {data.nbytes} -> {stored} bytes")
