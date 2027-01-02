import datetime as dt
import json
import subprocess

from fiscalclock import FiscalCalendar

cal = FiscalCalendar({
    "spec_version": 1,
    "year": {"type": "fixed_date", "start": {"month": 4, "day": 1}},
    "week": {"starts_on": "monday", "numbering": "contains_start"},
    "subdivision": {"type": "calendar_months", "month_start_day": 1, "quarters": [3, 3, 3, 3]},
    "naming": {"default": "fy", "schemes": {"fy": {"year_number": "start",
               "templates": {"year": "FY {yyyy}-{yy_next}", "quarter": "Q{q} FY {yyyy}-{yy_next}"}}}},
})

fy = cal.period("year", 2023)
assert fy.start == dt.date(2023, 4, 1)
assert fy.last_day == dt.date(2024, 3, 31)

request = {"jsonrpc": "2.0", "id": 0, "method": "initialize",
           "params": {"protocolVersion": "2025-11-25", "capabilities": {},
                      "clientInfo": {"name": "conda-test", "version": "1"}}}
reply = subprocess.run(["fiscalclock-mcp"], input=json.dumps(request) + "\n",
                       capture_output=True, text=True, check=True, timeout=60)
assert json.loads(reply.stdout)["result"]["serverInfo"]["name"] == "fiscalclock", reply.stdout
