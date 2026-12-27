# Sourced by build.sh. Map Chromium/ANGLE GN targets to conda-forge libraries.
mkdir -p third_party/spirv-headers/src third_party/spirv-tools/src
cat > third_party/spirv-headers/src/BUILD.gn <<'GN'
config("spirv_include") {
  prefix = getenv("PREFIX")
  if (is_win) {
    prefix = string_replace(getenv("LIBRARY_PREFIX"), "\\", "/")
  }
  include_dirs = [ prefix + "/include" ]
}
group("spv_headers") { public_configs = [ ":spirv_include" ] }
GN
cat > third_party/spirv-tools/src/BUILD.gn <<'GN'
config("spirv_include") {
  prefix = getenv("PREFIX")
  if (is_win) {
    prefix = string_replace(getenv("LIBRARY_PREFIX"), "\\", "/")
  }
  include_dirs = [ prefix + "/include" ]
}
config("spirv_link") {
  prefix = getenv("PREFIX")
  if (is_win) {
    prefix = string_replace(getenv("LIBRARY_PREFIX"), "\\", "/")
    libs = [ "SPIRV-Tools.lib" ]
  } else {
    libs = [ "SPIRV-Tools" ]
  }
  lib_dirs = [ prefix + "/lib" ]
}
group("spvtools_headers") { public_configs = [ ":spirv_include" ] }
group("spvtools_val") { public_configs = [ ":spirv_include", ":spirv_link" ] }
GN
if [[ "$target_platform" == linux-* ]]; then
mkdir -p third_party/vulkan-headers/src third_party/vulkan-loader/src third_party/vulkan-tools/src \
    third_party/vulkan_memory_allocator third_party/libdrm
cat > third_party/vulkan-headers/src/BUILD.gn <<'GN'
config("vulkan_include") {
  include_dirs = [ getenv("PREFIX") + "/include" ]
  defines = [ "VK_NO_PROTOTYPES", "VK_USE_PLATFORM_XCB_KHR", "VK_USE_PLATFORM_WAYLAND_KHR" ]
}
group("vulkan_headers") { public_configs = [ ":vulkan_include" ] }
GN
# Vulkan loader supplied by the conda runtime, mock ICD not built in this distribution.
printf '%s\n' 'group("libvulkan") {}' > third_party/vulkan-loader/src/BUILD.gn
printf '%s\n' 'group("VkICD_mock_icd") {}' > third_party/vulkan-tools/src/BUILD.gn
cat > third_party/vulkan_memory_allocator/BUILD.gn <<'GN'
config("vma_config") {
  include_dirs = [ getenv("PREFIX") + "/include/vma" ]
  defines = [ "VMA_DYNAMIC_VULKAN_FUNCTIONS=0", "VMA_STATIC_VULKAN_FUNCTIONS=0", "VMA_USE_STL_CONTAINERS=1" ]
}
source_set("vulkan_memory_allocator") {
  sources = [ "vma.cpp" ]
  public_configs = [ ":vma_config" ]
  deps = [ "//third_party/vulkan-headers/src:vulkan_headers" ]
}
GN
printf '%s\n' '#define VMA_IMPLEMENTATION' '#include <vk_mem_alloc.h>' > third_party/vulkan_memory_allocator/vma.cpp
cp "$PREFIX/include/volk.h" "$PREFIX/include/volk.c" src/third_party/volk/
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
if [[ "$target_platform" == linux-* ]]; then
cat > third_party/libdrm/BUILD.gn <<'GN'
import("//build/config/linux/pkg_config.gni")
pkg_config("drm_config") { packages = [ "libdrm" ] }
group("libdrm") { public_configs = [ ":drm_config" ] }
GN
fi
# Avoid compiling ANGLE's vendored xxhash implementation.
# Rewrite only the GN target and the vendored include path.
while IFS= read -r line; do
    case "$line" in
        *'"src/common/third_party/xxhash",'*) continue ;;
        'angle_source_set("xxhash") {')
            cat <<'GN'
config("xxhash_config") {
  if (is_win) {
    prefix = string_replace(getenv("LIBRARY_PREFIX"), "\\", "/")
    libs = [ "xxhash.lib" ]
  } else {
    prefix = getenv("PREFIX")
    libs = [ "xxhash" ]
  }
  include_dirs = [ prefix + "/include" ]
  lib_dirs = [ prefix + "/lib" ]
}
group("xxhash") { public_configs = [ ":xxhash_config" ] }
GN
            while IFS= read -r line && [[ "$line" != '}' ]]; do :; done
            ;;
        *) printf '%s\n' "$line" ;;
    esac
done < BUILD.gn > BUILD.gn.new
mv BUILD.gn.new BUILD.gn
