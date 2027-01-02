package sdl2

@(private)
conda_lib_dir :: `"` + ODIN_ROOT + `../../lib"`
@(private)
conda_flags :: "-L" + conda_lib_dir + " -Wl,-rpath," + conda_lib_dir
