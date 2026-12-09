import ctypes
import os

lib = ctypes.CDLL(os.path.join(os.environ["PREFIX"], "lib", "librockCompiler.so"))
assert hasattr(lib, "mlirContextCreate"), "missing mlirContextCreate symbol"

lib.miirCreateHandle.restype = ctypes.c_void_p
lib.miirCreateHandle.argtypes = [ctypes.c_char_p]
lib.miirGetKernelCount.restype = ctypes.c_int
lib.miirGetKernelCount.argtypes = [ctypes.c_void_p]
lib.miirLowerBin.restype = ctypes.c_int
lib.miirLowerBin.argtypes = [ctypes.c_void_p]
lib.miirBufferGet.restype = ctypes.c_int
lib.miirBufferGet.argtypes = [
    ctypes.c_void_p,
    ctypes.c_char_p,
    ctypes.POINTER(ctypes.c_size_t),
]
lib.miirDestroyHandle.restype = ctypes.c_int
lib.miirDestroyHandle.argtypes = [ctypes.c_void_p]

# Upstream conv2d test options from mlir/test/mlir-rock-lib/archname.mlir.
options = (
    b"--operation conv --arch amdgcn-amd-amdhsa:gfx90a:sramecc+:xnack- "
    b"--num_cu 64 --in_type fp32 --fil_type fp32 --out_type fp32 "
    b"--fil_layout GNCHW --in_layout NGCHW --out_layout NGCHW "
    b"--batchsize 64 --in_channels 1024 --out_channels 1024 "
    b"--in_h 14 --in_w 14 --out_h 14 --out_w 14 --fil_h 1 --fil_w 1 "
    b"--dilation_h 1 --dilation_w 1 --conv_stride_h 1 --conv_stride_w 1 "
    b"--padding_h 0 --padding_w 0 --kernel_name conv_nchw_kcyx_nkhw "
    b"--groupsize 1 --kernel_id 0"
)

handle = lib.miirCreateHandle(options)
assert handle, "miirCreateHandle failed"
try:
    assert lib.miirGetKernelCount(handle) >= 1, "miirGetKernelCount returned < 1"
    assert lib.miirLowerBin(handle) == 0, "miirLowerBin failed"
    size = ctypes.c_size_t(0)
    assert lib.miirBufferGet(handle, None, ctypes.byref(size)) == 0
    assert size.value > 0, "empty code object"
    buf = ctypes.create_string_buffer(size.value)
    assert lib.miirBufferGet(handle, buf, ctypes.byref(size)) == 0
    assert buf.raw[:4] == b"\x7fELF", "code object is not an ELF binary"
    print(f"lowered conv for gfx90a: {size.value} bytes of HSACO")
finally:
    assert lib.miirDestroyHandle(handle) == 0
