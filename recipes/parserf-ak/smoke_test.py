"""Read every table of all five datasets from the installed package."""

from parserf_ak import (
    CrustalFaultDataset,
    FaultModel,
    FaultSystemDataset,
    GridDataset,
    InterfaceDataset,
    ZoneDataset,
)

model = FaultModel.NSHMP_2023_AK
faults = CrustalFaultDataset(model)
system = FaultSystemDataset(model)
interface = InterfaceDataset(model)
zones = ZoneDataset(model)
grids = GridDataset(model)

tables = [
    faults.data.faults,
    faults.mfd.characteristic(),
    faults.mfd.gr(),
    system.data.parents,
    system.data.subsections,
    system.mfd.ruptures(),
    interface.data.sections,
    interface.mfd.ruptures(),
    zones.polygons,
    zones.mfd,
    zones.nodes,
]
for grid in (grids.crustal, grids.slab, grids.interface_lo_mag, grids.interface_hi_mag):
    tables += [grid.nodes(), grid.mfd]

assert all(len(table) > 0 for table in tables)
print(f"Loaded {len(tables)} tables.")
