import polars as pl
import polars_readstat as pr

df = pl.DataFrame({"a": [1, 2, None], "b": ["x", "y", "z"]})
for ext in ("dta", "sav"):
    path = f"smoke.{ext}"
    pr.write_readstat(df, path)
    out = pr.read_readstat(path)
    assert out.shape == (3, 2), (ext, out)
    assert out["b"].to_list() == ["x", "y", "z"], (ext, out)
    print(ext, "ok")
