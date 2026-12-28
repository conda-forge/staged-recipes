set -euo pipefail
install_prefix="$PREFIX"
if [[ "$target_platform" == win-* ]]; then
    install_prefix="$LIBRARY_PREFIX"
fi
export ANGLE_DEP_PREFIX="$install_prefix"
cp "$ANGLE_DEP_PREFIX/include/volk.h" "$ANGLE_DEP_PREFIX/include/volk.c" src/third_party/volk/
base64 -d < compression_utils_portable.cc.base64 > third_party/zlib/google/compression_utils_portable.cc
base64 -d < compression_utils_portable.h.base64 > third_party/zlib/google/compression_utils_portable.h

cat > build/config/gclient_args.gni <<'GN'
checkout_angle_internal = false
checkout_angle_mesa = false
checkout_angle_restricted_traces = false
generate_location_tags = false
GN

# Standalone GN build using conda-provided dependencies.
mkdir -p out
cat > out/args.gn <<'GN'
angle_enable_null = false
is_component_build = true
is_debug = false
symbol_level = 0
use_sysroot = false
use_glib = false
use_custom_libcxx = false
use_siso = false
use_lld = false
treat_warnings_as_errors = false
angle_build_tests = false
build_angle_deqp_tests = false
angle_enable_abseil = false
angle_has_astc_encoder = false
angle_has_rapidjson = false
angle_enable_wgpu = false
angle_enable_vulkan = true
angle_shared_libvulkan = true
angle_enable_swiftshader = false
angle_libs_suffix = "_angle"
GN

script_executable="$BUILD_PREFIX/bin/python"
case "$target_platform" in
    linux-*)
        # Chromium's upstream unbundle toolchain reads CC/CXX and CFLAGS/LDFLAGS.
        cat >> out/args.gn <<'GN'
is_clang = false
custom_toolchain = "//build/toolchain/linux/unbundle:default"
host_toolchain = "//build/toolchain/linux/unbundle:default"
angle_use_gbm = true
use_libpci = false
GN
        ;;
    osx-*)
        clang_resource_dir="$("$CC" --print-resource-dir)"
        cat >> out/args.gn <<GN
is_clang = true
use_system_xcode = true
clang_version = "${clang_resource_dir##*/}"
clang_base_path = "$BUILD_PREFIX"
mac_deployment_target = "$MACOSX_DEPLOYMENT_TARGET"
mac_min_system_version = "$MACOSX_DEPLOYMENT_TARGET"
GN
        if [[ -n "${CONDA_BUILD_SYSROOT:-}" ]]; then
            printf 'mac_sdk_path = "%s"\n' "$CONDA_BUILD_SYSROOT" >> out/args.gn
        fi
        ;;
    win-*)
        export DEPOT_TOOLS_WIN_TOOLCHAIN=0
        export GYP_MSVS_VERSION=2022
        printf '%s\n' "${SOURCE_DATE_EPOCH:-1755561600}" > build/util/LASTCHANGE.committime
        cat >> out/args.gn <<'GN'
is_clang = false
GN
        script_executable="$BUILD_PREFIX/python.exe"
        ;;
esac
gn gen out --script-executable="$script_executable"
ninja -C out -j "$CPU_COUNT" libEGL libGLESv2

mkdir -p "$install_prefix/lib" "$install_prefix/include/angle" "$install_prefix/share/unofficial-angle" "$install_prefix/lib/pkgconfig"
case "$target_platform" in
    linux-*) install -m 755 out/libEGL_angle.so out/libGLESv2_angle.so "$install_prefix/lib/" ;;
    osx-*) install -m 755 out/libEGL_angle.dylib out/libGLESv2_angle.dylib "$install_prefix/lib/" ;;
    win-*)
        mkdir -p "$install_prefix/bin"
        for library in libEGL_angle libGLESv2_angle; do
            cp "out/$library.dll" "$install_prefix/bin/"
            cp "out/$library.dll.lib" "$install_prefix/lib/$library.lib"
        done
        ;;
esac
cp -R include/EGL include/GLES include/GLES2 include/GLES3 include/KHR "$install_prefix/include/angle/"
cat > "$install_prefix/share/unofficial-angle/unofficial-angle-config.cmake" <<'CMAKE'
get_filename_component(_angle_prefix "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
foreach(_library IN ITEMS EGL GLESv2)
    if(NOT TARGET unofficial::angle::lib${_library})
        add_library(unofficial::angle::lib${_library} SHARED IMPORTED)
        if(WIN32)
            set_target_properties(unofficial::angle::lib${_library} PROPERTIES
                IMPORTED_LOCATION "${_angle_prefix}/bin/lib${_library}_angle.dll"
                IMPORTED_IMPLIB "${_angle_prefix}/lib/lib${_library}_angle.lib")
        else()
            set_target_properties(unofficial::angle::lib${_library} PROPERTIES
                IMPORTED_LOCATION "${_angle_prefix}/lib/lib${_library}_angle${CMAKE_SHARED_LIBRARY_SUFFIX}")
        endif()
        set_target_properties(unofficial::angle::lib${_library} PROPERTIES
            INTERFACE_INCLUDE_DIRECTORIES "${_angle_prefix}/include/angle")
    endif()
endforeach()
CMAKE
cat > "$install_prefix/lib/pkgconfig/angle.pc" <<PC
prefix=\${pcfiledir}/../..
libdir=\${prefix}/lib
includedir=\${prefix}/include/angle
Name: angle
Description: OpenGL ES implementation
Version: $PKG_VERSION
Libs: -L\${libdir} -lEGL_angle -lGLESv2_angle
Cflags: -I\${includedir}
PC
# Preserve the licenses of the Vulkan header/source components compiled into ANGLE.
sed '/^#ifndef /,$d' "$install_prefix/include/vma/vk_mem_alloc.h" > LICENSE.vma
sed -n '/^ [*] Copyright (c) /,$p' src/third_party/volk/volk.h > LICENSE.volk
