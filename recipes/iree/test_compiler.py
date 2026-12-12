import argparse
from io import BytesIO
from zipfile import ZipFile

import iree.compiler as ic
from iree.compiler import ir
import iree.runtime as rt
import numpy as np


source = """
func.func @add(%lhs: tensor<4xf32>, %rhs: tensor<4xf32>) -> tensor<4xf32> {
  %result = stablehlo.add %lhs, %rhs : tensor<4xf32>
  return %result : tensor<4xf32>
}
"""
lhs = np.arange(4, dtype=np.float32)
rhs = np.full(4, 2.0, dtype=np.float32)

artifact_targets = {
    "wasm32": ("llvm-cpu", ["--iree-llvmcpu-target-triple=wasm32-unknown-unknown"]),
    "wasm64": ("llvm-cpu", ["--iree-llvmcpu-target-triple=wasm64-unknown-unknown"]),
    "metal": ("metal-spirv", ["--iree-metal-compile-to-metallib=false"]),
    "vulkan": ("vulkan-spirv", ["--iree-vulkan-target=rdna3"]),
    "webgpu": ("webgpu-spirv", []),
    "cuda": ("cuda", ["--iree-cuda-target=sm_80"]),
    "rocm": ("rocm", ["--iree-rocm-target=gfx942"]),
}
gpu_drivers = {"metal": "metal", "vulkan": "vulkan", "cuda": "cuda", "rocm": "hip"}
parser = argparse.ArgumentParser()
parser.add_argument(
    "--compile-only", choices=artifact_targets, action="append", default=[]
)
parser.add_argument("--run-on", choices=gpu_drivers, action="append", default=[])
args = parser.parse_args()

with ir.Context() as context:
    ir.Module.parse("module {}", context=context)

torch_source = """
func.func @relu(%arg: !torch.vtensor<[4],f32>) -> !torch.vtensor<[4],f32> {
  %result = torch.aten.relu %arg : !torch.vtensor<[4],f32> -> !torch.vtensor<[4],f32>
  return %result : !torch.vtensor<[4],f32>
}
"""
vmfb = ic.compile_str(torch_source, input_type="torch", target_backends=["vmvx"])
module = rt.load_vm_flatbuffer(vmfb, driver="local-task")
values = lhs - rhs
np.testing.assert_array_equal(np.asarray(module.relu(values)), np.maximum(values, 0))

for backend in ("vmvx", "llvm-cpu"):
    extra_args = ["--iree-llvmcpu-target-cpu=generic"] if backend == "llvm-cpu" else []
    vmfb = ic.compile_str(
        source, input_type="stablehlo", target_backends=[backend], extra_args=extra_args
    )
    module = rt.load_vm_flatbuffer(vmfb, driver="local-task")
    np.testing.assert_array_equal(np.asarray(module.add(lhs, rhs)), lhs + rhs)

for target in dict.fromkeys(args.compile_only + args.run_on):
    backend, extra_args = artifact_targets[target]
    vmfb = ic.compile_str(
        source, input_type="stablehlo", target_backends=[backend], extra_args=extra_args
    )
    with ZipFile(BytesIO(vmfb)) as archive:
        assert archive.read("module.fb")[8:12] == b"IREE"
        if target in ("wasm32", "wasm64"):
            kernels = [
                archive.read(name)
                for name in archive.namelist()
                if name.endswith(".wasm")
            ]
            assert kernels and all(kernel.startswith(b"\x00asm") for kernel in kernels)
        if target == "webgpu":
            shaders = [
                archive.read(name)
                for name in archive.namelist()
                if name.endswith("_webgpu_wgsl_fb.fb")
            ]
            assert shaders and all(
                shader.startswith(b"WGS1") and b"@compute" in shader
                for shader in shaders
            )
    if target in args.run_on:
        module = rt.load_vm_flatbuffer(vmfb, driver=gpu_drivers[target])
        np.testing.assert_array_equal(np.asarray(module.add(lhs, rhs)), lhs + rhs)
