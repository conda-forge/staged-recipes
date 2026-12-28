# Sourced by build.sh. Map Chromium/ANGLE GN targets to conda-forge libraries.
mkdir -p third_party/spirv-headers/src third_party/spirv-tools/src
cat > third_party/spirv-headers/src/BUILD.gn <<'GN'
config("spirv_include") {
  include_dirs = [ string_replace(getenv("ANGLE_DEP_PREFIX"), "\\", "/") + "/include" ]
}
group("spv_headers") { public_configs = [ ":spirv_include" ] }
GN
cat > third_party/spirv-tools/src/BUILD.gn <<'GN'
config("spirv_include") {
  include_dirs = [ string_replace(getenv("ANGLE_DEP_PREFIX"), "\\", "/") + "/include" ]
}
config("spirv_link") {
  lib_dirs = [ string_replace(getenv("ANGLE_DEP_PREFIX"), "\\", "/") + "/lib" ]
  if (is_win) {
    libs = [ "SPIRV-Tools.lib" ]
  } else {
    libs = [ "SPIRV-Tools" ]
  }
}
group("spvtools_headers") { public_configs = [ ":spirv_include" ] }
group("spvtools_val") { public_configs = [ ":spirv_include", ":spirv_link" ] }
GN
mkdir -p third_party/vulkan-headers/src third_party/vulkan-loader/src third_party/vulkan-tools/src \
    third_party/vulkan_memory_allocator
cat > third_party/vulkan-headers/src/BUILD.gn <<'GN'
config("vulkan_include") {
  include_dirs = [ string_replace(getenv("ANGLE_DEP_PREFIX"), "\\", "/") + "/include" ]
  defines = [ "VK_NO_PROTOTYPES" ]
  if (is_win) {
    defines += [ "VK_USE_PLATFORM_WIN32_KHR" ]
  } else if (is_mac) {
    defines += [ "VK_USE_PLATFORM_METAL_EXT" ]
  } else {
    defines += [ "VK_USE_PLATFORM_XCB_KHR", "VK_USE_PLATFORM_WAYLAND_KHR" ]
  }
}
group("vulkan_headers") { public_configs = [ ":vulkan_include" ] }
GN
# Vulkan loader supplied by the conda runtime, mock ICD not built in this distribution.
printf '%s\n' 'group("libvulkan") {}' > third_party/vulkan-loader/src/BUILD.gn
printf '%s\n' 'group("VkICD_mock_icd") {}' > third_party/vulkan-tools/src/BUILD.gn
cat > third_party/vulkan_memory_allocator/BUILD.gn <<'GN'
config("vma_config") {
  include_dirs = [ string_replace(getenv("ANGLE_DEP_PREFIX"), "\\", "/") + "/include/vma" ]
  defines = [ "VMA_DYNAMIC_VULKAN_FUNCTIONS=0", "VMA_STATIC_VULKAN_FUNCTIONS=0", "VMA_USE_STL_CONTAINERS=1" ]
}
source_set("vulkan_memory_allocator") {
  sources = [ "vma.cpp" ]
  public_configs = [ ":vma_config" ]
  deps = [ "//third_party/vulkan-headers/src:vulkan_headers" ]
}
GN
printf '%s\n' '#define VMA_IMPLEMENTATION' '#include <vk_mem_alloc.h>' > third_party/vulkan_memory_allocator/vma.cpp
cp "$ANGLE_DEP_PREFIX/include/volk.h" "$ANGLE_DEP_PREFIX/include/volk.c" src/third_party/volk/
if [[ "$target_platform" == linux-* ]]; then
mkdir -p third_party/libdrm
cat > third_party/libdrm/BUILD.gn <<'GN'
import("//build/config/linux/pkg_config.gni")
pkg_config("drm_config") { packages = [ "libdrm" ] }
group("libdrm") { public_configs = [ ":drm_config" ] }
GN
fi
mkdir -p third_party/zlib/google
cat > third_party/zlib/BUILD.gn <<'GN'
config("zlib_config") {
  if (is_win) {
    prefix = string_replace(getenv("LIBRARY_PREFIX"), "\\", "/")
    libs = [ "zlib.lib" ]
  } else {
    prefix = getenv("PREFIX")
    libs = [ "z" ]
  }
  include_dirs = [ prefix + "/include" ]
  lib_dirs = [ prefix + "/lib" ]
}
GN
cat > third_party/zlib/google/BUILD.gn <<'GN'
source_set("compression_utils_portable") {
  sources = [ "compression_utils_portable.cc", "compression_utils_portable.h" ]
  public_configs = [ "//third_party/zlib:zlib_config" ]
}
GN
base64 -d < compression_utils_portable.cc.base64 > third_party/zlib/google/compression_utils_portable.cc
base64 -d < compression_utils_portable.h.base64 > third_party/zlib/google/compression_utils_portable.h
