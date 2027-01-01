import sys
from importlib.metadata import version

import pandas as pd

from fewspy import TimeSeriesSet, __version__

expected_version = sys.argv[1]
assert version("fewspy") == __version__ == expected_version

timestamp = {"date": "2025-01-01", "time": "01:00:00"}
series = TimeSeriesSet.from_dict(
    {
        "timeZone": "1.0",
        "timeSeries": [
            {
                "header": {
                    "type": "instantaneous",
                    "locationId": "station",
                    "parameterId": "level",
                    "timeStep": {"unit": "hour", "multiplier": "1"},
                    "startDate": timestamp,
                    "endDate": timestamp,
                },
                "events": [{**timestamp, "value": "1.25", "flag": "0"}],
            }
        ],
    }
)
frame = series.to_df()
assert frame.shape == (1, 1)
# Fewspy normalizes event times to UTC without adding timezone metadata.
assert frame.index[0] == pd.Timestamp("2025-01-01 00:00:00")
assert frame[("station", "level")].iloc[0] == 1.25
