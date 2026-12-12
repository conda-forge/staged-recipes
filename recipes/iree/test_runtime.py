from importlib.metadata import version
import platform
import sys

import iree.runtime as rt


assert version("iree-base-runtime") == sys.argv[1]
for driver in ("local-sync", "local-task"):
    rt.get_device(driver)

drivers = rt.HalDriver.query()
if sys.platform == "linux":
    assert "vulkan" in drivers
elif sys.platform == "darwin" and platform.machine() == "arm64":
    assert "metal" in drivers

calls = []


class Callbacks:
    def __init__(self, interface):
        pass

    def record(self):
        calls.append("called")


interface = rt.PyModuleInterface("runtime_smoke", Callbacks)
interface.export("record", "0v", Callbacks.record)
module = interface.create()
context = rt.VmContext(rt.VmInstance(), modules=(module,))
context.invoke(
    module.lookup_function("record"), rt.VmVariantList(0), rt.VmVariantList(0)
)
assert calls == ["called"]
