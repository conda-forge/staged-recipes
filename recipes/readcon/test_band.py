import json

import readcon

frames = readcon.read_con("bench/fidelity/fixtures/neb_band_3.con")
metadata = [frame.metadata for frame in frames]
records = [json.loads(item) if isinstance(item, str) else item for item in metadata]
assert [record["neb_bead"] for record in records] == [0, 1, 2]
assert all(record["units"]["energy"] == "eV" for record in records)
