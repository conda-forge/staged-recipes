import ctypes
import os

lib = ctypes.CDLL(os.path.join(os.environ["PREFIX"], "lib", "librocsolver.so"))
lib.rocsolver_get_version_string_size.restype = ctypes.c_int
lib.rocsolver_get_version_string_size.argtypes = [ctypes.POINTER(ctypes.c_size_t)]
lib.rocsolver_get_version_string.restype = ctypes.c_int
lib.rocsolver_get_version_string.argtypes = [ctypes.c_char_p, ctypes.c_size_t]

size = ctypes.c_size_t(0)
assert lib.rocsolver_get_version_string_size(ctypes.byref(size)) == 0
assert size.value > 1, "empty version string"
buf = ctypes.create_string_buffer(size.value)
assert lib.rocsolver_get_version_string(buf, size.value) == 0
print(f"rocsolver library version: {buf.value.decode()}")
