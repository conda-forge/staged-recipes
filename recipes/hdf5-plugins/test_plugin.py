import importlib.util
import os
import shutil
import subprocess
import sys
import tempfile

import h5py
import numpy as np

assert importlib.util.find_spec("hdf5plugin") is None, "hdf5plugin must not be installed"

rng = np.random.default_rng(0)
ramp = np.arange(256 * 256).reshape(256, 256)
INTEGERS = {
    "uint8": ((ramp % 7) + rng.integers(0, 2, ramp.shape)).astype(np.uint8),
    "uint16": ((ramp // 3) + rng.integers(0, 4, ramp.shape)).astype(np.uint16),
}


def filter_ids(dset):
    plist = dset.id.get_create_plist()
    return [plist.get_filter(i)[0] for i in range(plist.get_nfilters())]


def chunk_masks(dset):
    return {dset.id.get_chunk_info(i).filter_mask for i in range(dset.id.get_num_chunks())}


def check_applied(dset, fid, raw_nbytes):
    # Optional filters that fail are skipped per chunk instead of raising.
    assert filter_ids(dset) == [fid], filter_ids(dset)
    assert chunk_masks(dset) == {0}, chunk_masks(dset)
    stored = dset.id.get_storage_size()
    assert 0 < stored < raw_nbytes, (stored, raw_nbytes)
    return stored


def roundtrip(path, fid, opts, arrays, chunks=(64, 64)):
    with h5py.File(path, "w") as f:
        for name, data in arrays.items():
            f.create_dataset(name, data=data, chunks=chunks, compression=fid, compression_opts=opts)
    out = {}
    with h5py.File(path, "r") as f:
        for name, data in arrays.items():
            dset = f[name]
            stored = check_applied(dset, fid, data.nbytes)
            out[name] = dset[()]
            assert out[name].dtype == data.dtype, (out[name].dtype, data.dtype)
            print(f"{fid} opts={opts} {name}: {data.nbytes} -> {stored} bytes")
    return out


def lossless(path, fid, opts_list, arrays):
    assert h5py.h5z.filter_avail(fid), f"filter {fid} not found in the default plugin path"
    for opts in opts_list:
        out = roundtrip(path, fid, opts, arrays)
        for name, data in arrays.items():
            assert out[name].tobytes() == data.tobytes(), (name, opts)


def test_zstd(path):
    ref = os.path.join("ZSTD", "example", "testfiles", "h5ex_d_zstd.h5")
    with h5py.File(ref, "r") as f:
        data = f["DS1"][()]
    expected = (np.arange(2 * 512 * 1024) % 256).astype(np.uint8).reshape(2, 512, 1024)
    assert data.dtype == np.uint8 and np.array_equal(data, expected)
    lossless(path, 32015, [(1,), (3,), (19,), None], INTEGERS)


def test_blosc2(path):
    lossless(path, 32026, [(0, 0, 0, 0, 5, 1, 1), (0, 0, 0, 0, 5, 2, 5)], INTEGERS)


def test_blosc(path):
    lossless(path, 32001, [(0, 0, 0, 0, 5, 1, 0), (0, 0, 0, 0, 5, 1, 1)], INTEGERS)


def test_lz4(path):
    lossless(path, 32004, [(0,), (1 << 14,)], INTEGERS)


def test_bitshuffle(path):
    lossless(path, 32008, [(0, 2)], INTEGERS)


def test_bzip2(path):
    lossless(path, 307, [(1,), (9,)], INTEGERS)


def test_jpeg(path):
    assert h5py.h5z.filter_avail(32019)
    rows, cols = 128, 256
    y, x = np.mgrid[0:rows, 0:cols]
    image = (127 + 100 * np.sin(x / 20) * np.cos(y / 15)).astype(np.uint8)
    out = roundtrip(path, 32019, (90, cols, rows, 0), {"image": image}, chunks=(rows, cols))
    err = np.abs(out["image"].astype(int) - image.astype(int))
    assert err.max() <= 16 and err.mean() < 2, (err.max(), err.mean())


def test_bitgroom(path):
    assert h5py.h5z.filter_avail(32022)
    nsd = 3
    data = (100 + rng.normal(0, 1, (256, 256))).astype(np.float32)
    sizes = {}
    for label, use_bitgroom in (("deflate", False), ("bitgroom+deflate", True)):
        with h5py.File(path, "w") as f:
            dcpl = h5py.h5p.create(h5py.h5p.DATASET_CREATE)
            dcpl.set_chunk((64, 64))
            if use_bitgroom:
                dcpl.set_filter(32022, h5py.h5z.FLAG_MANDATORY, (nsd,))
            dcpl.set_deflate(6)
            space = h5py.h5s.create_simple(data.shape)
            h5py.h5d.create(f.id, b"x", h5py.h5t.NATIVE_FLOAT, space, dcpl=dcpl)
            f["x"][...] = data
        with h5py.File(path, "r") as f:
            dset = f["x"]
            assert chunk_masks(dset) == {0}
            sizes[label] = dset.id.get_storage_size()
            out = dset[()]
        print(f"32022 {label}: {data.nbytes} -> {sizes[label]} bytes")
    # Bit grooming zeroes low mantissa bits but keeps nsd significant digits.
    assert not np.array_equal(out, data)
    assert np.allclose(out, data, rtol=10.0 ** -nsd, atol=0)
    assert sizes["bitgroom+deflate"] < 0.8 * sizes["deflate"], sizes


def test_lzf(path):
    # h5py registers its own built-in LZF filter (32000) on import, so the
    # plugin is exercised through HDF5's command-line tools instead.
    tools = {t: shutil.which(t) for t in ("h5repack", "h5dump")}
    assert all(tools.values()), tools
    data = INTEGERS["uint16"]
    by_h5py, decoded, by_plugin = (os.path.join(os.path.dirname(path), n) for n in ("a.h5", "b.h5", "c.h5"))
    with h5py.File(by_h5py, "w") as f:
        f.create_dataset("x", data=data, chunks=(64, 64), compression="lzf")
    # Decode h5py's LZF chunks with the plugin.
    subprocess.run([tools["h5repack"], "-f", "NONE", by_h5py, decoded], check=True)
    with h5py.File(decoded, "r") as f:
        assert filter_ids(f["x"]) == [] and f["x"][()].tobytes() == data.tobytes()
    # Encode with the plugin, then decode with h5py's built-in filter.
    subprocess.run([tools["h5repack"], "-f", "UD=32000,0,0", decoded, by_plugin], check=True)
    with h5py.File(by_plugin, "r") as f:
        stored = check_applied(f["x"], 32000, data.nbytes)
        assert f["x"][()].tobytes() == data.tobytes()
    print(f"32000 h5repack: {data.nbytes} -> {stored} bytes")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        globals()[f"test_{sys.argv[1]}"](os.path.join(tmp, "test.h5"))
