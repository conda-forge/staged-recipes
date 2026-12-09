from pathlib import Path
import os

import easi
import numpy as np

assert easi.__version__ == "1.7.1"

groups = np.array([1], dtype=np.intc)
coordinates = np.array([[2.0, -1.0, 0.0]])

try:
    os.chdir("easi/examples")
    values = easi.evaluate_model(coordinates, groups, ["rho"], "101_asagi.yaml")
    np.testing.assert_allclose(values["rho"], [1.0])

    lua_model = Path("test_lua.yaml")
    lua_model.write_text("""\
!LuaMap
returns: [rho]
function: |
  function f(x)
    return {rho = 10 + x["x"]}
  end
""")
    values = easi.evaluate_model(coordinates, groups, ["rho"], str(lua_model))
    np.testing.assert_allclose(values["rho"], [12.0])
finally:
    easi.finalizeMPI()

print(f"Verified easi {easi.__version__} with ASAGI and Lua")
