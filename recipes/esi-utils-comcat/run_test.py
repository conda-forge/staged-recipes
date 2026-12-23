"""Check the installed ComCat query module without contacting USGS."""

from importlib.metadata import version
import json
import os
from types import SimpleNamespace
from unittest.mock import patch

from esi_utils_comcat import query

assert version("esi-utils-comcat") == os.environ["PKG_VERSION"]
event = {
    "id": "us1234",
    "properties": {"ids": ",us1234,ci5678,", "sources": ",us,ci,"},
}
response = SimpleNamespace(status_code=200, text=json.dumps(event))
with patch.object(query.requests, "get", return_value=response) as get:
    info = query.ComCatInfo("us1234")
get.assert_called_once_with(
    query.URL_TEMPLATE.replace("[EVENTID]", "us1234"), timeout=query.TIMEOUT
)
assert info.getAssociatedIds() == ("us1234", ["ci5678"])
assert info.getAssociatedSources() == ("us", ["ci"])
