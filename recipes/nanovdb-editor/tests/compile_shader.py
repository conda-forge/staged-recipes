import sys

from nanovdb_editor import Compiler

compiler = Compiler()
compiler.create_instance()
ok = compiler.compile_shader(sys.argv[1], entry_point_name="computeMain")
if not ok:
    sys.exit("shader compilation failed:\n" + (compiler.get_diagnostics() or "<no diagnostics>"))
print("shader compiled")
