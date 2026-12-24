# Runs without a display (the test sets no DISPLAY): PySAGA must work headless.
from PySAGA import saga_api as s

print(s.SAGA_API_Get_Version())

libs = s.SG_Get_Tool_Library_Manager()
libs.Add_Default_Libraries()
n = libs.Get_Count()
print("tool libraries:", n)
assert n > 0, "no SAGA tool libraries loaded"

# these link saga_gdi: they load only when that library is installed too
names = {libs.Get_Library(i).Get_Library_Name().c_str() for i in range(n)}
missing = {"io_stac", "statistics_kriging", "vis_3d_viewer"} - names
assert not missing, f"tool libraries not loaded: {sorted(missing)}"

# random 100x100 DEM, then slope
dem_tool = libs.Create_Tool("grid_calculus", 6)
for k, v in {"TARGET_USER_XMIN": 0, "TARGET_USER_XMAX": 99,
             "TARGET_USER_YMIN": 0, "TARGET_USER_YMAX": 99,
             "TARGET_USER_SIZE": 1}.items():
    assert dem_tool.Set_Parameter(k, v), k
assert dem_tool.Execute(), "Random Terrain failed"
dem = dem_tool.Get_Parameter("TARGET_OUT_GRID").asGrid()
assert dem.Get_NX() == 100 and dem.Get_NY() == 100

slope_tool = libs.Create_Tool("ta_morphometry", 0)
assert slope_tool.Set_Parameter("ELEVATION", dem)
assert slope_tool.Execute(), "Slope failed"
slope = slope_tool.Get_Parameter("SLOPE").asGrid()
print("slope max (rad):", slope.Get_Max())
assert slope.Get_Max() > 0
