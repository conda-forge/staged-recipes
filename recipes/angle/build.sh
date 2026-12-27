set -euo pipefail
set +x
source "$RECIPE_DIR/gn-system-deps.sh"
set -x

cat > build/config/gclient_args.gni <<'GN'
checkout_angle_internal = false
checkout_angle_mesa = false
checkout_angle_restricted_traces = false
generate_location_tags = false
GN

if [[ "$target_platform" != win-* ]]; then
# GN uses unprefixed compiler names. Select the conda compilers.
mkdir -p conda-toolchain
cat > conda-toolchain/conda-compiler <<'SH'
#!/usr/bin/env bash
if [[ "${0##*/}" == gcc || "${0##*/}" == clang ]]; then
    compiler="$CC"
    compile_flags="$CFLAGS"
else
    compiler="$CXX"
    compile_flags="$CXXFLAGS"
fi
link_flags="$LDFLAGS"
for arg in "$@"; do
    case "$arg" in
        -c|-E|-S|-M|-MM) link_flags=; break ;;
    esac
done
# The activation flags are shell-separated compiler arguments.
exec "$compiler" $CPPFLAGS $compile_flags $link_flags "$@"
SH
chmod +x conda-toolchain/conda-compiler
if [[ "$target_platform" == linux-* ]]; then
    ln -s conda-compiler conda-toolchain/gcc
    ln -s conda-compiler conda-toolchain/g++
    ln -s "$(command -v "$AR")" conda-toolchain/ar
    ln -s "$(command -v "$NM")" conda-toolchain/nm
    ln -s "$(command -v "${READELF:-readelf}")" conda-toolchain/readelf
    export PATH="$PWD/conda-toolchain:$PATH"
else
    mkdir -p conda-toolchain/bin
    ln -s ../conda-compiler conda-toolchain/bin/clang
    ln -s ../conda-compiler conda-toolchain/bin/clang++
    ln -s "$BUILD_PREFIX/lib" conda-toolchain/lib
    for tool in llvm-ar llvm-nm llvm-objdump llvm-strip llvm-install-name-tool dsymutil; do
        if command -v "$tool" >/dev/null; then
            ln -s "$(command -v "$tool")" "conda-toolchain/bin/$tool"
        fi
    done
fi
fi

# Native standalone ANGLE GN build, mirroring the features of the verified CMake package.
gn_args='
    is_clang=false
    is_official_build=true
    is_component_build=true
    is_debug=false
    symbol_level=0
    use_sysroot=false
    use_glib=false
    use_custom_libcxx=false
    use_safe_libstdcxx=true
    use_siso=false
    use_lld=false
    use_thin_lto=false
    chrome_pgo_phase=0
    is_cfi=false
    treat_warnings_as_errors=false
    angle_build_tests=false
    build_angle_deqp_tests=false
    angle_enable_abseil=false
    angle_has_astc_encoder=false
    angle_has_rapidjson=false
    angle_enable_renderdoc=false
    angle_enable_swiftshader=false
    angle_enable_wgpu=false
    angle_libs_suffix="_angle"
'
case "$target_platform" in
    linux-*)
        gn_args="$gn_args angle_enable_vulkan=true angle_use_wayland=true angle_use_gbm=true angle_use_x11=true use_libpci=false"
        ;;
    osx-*)
        gn_args="${gn_args/is_clang=false/is_clang=true}"
        gn_args="$gn_args use_system_xcode=true enable_dsyms=false enable_stripping=false clang_use_chrome_plugins=false angle_enable_vulkan=false angle_build_vulkan_system_info=false"
        clang_resource_dir="$("$CC" --print-resource-dir)"
        gn_args="$gn_args clang_version=\"${clang_resource_dir##*/}\""
        gn_args="$gn_args clang_base_path=\"$PWD/conda-toolchain\" mac_deployment_target=\"$MACOSX_DEPLOYMENT_TARGET\" mac_min_system_version=\"$MACOSX_DEPLOYMENT_TARGET\""
        if [[ -n "${CONDA_BUILD_SYSROOT:-}" ]]; then
            gn_args="$gn_args mac_sdk_path=\"$CONDA_BUILD_SYSROOT\""
        fi
        ;;
    win-*)
        export DEPOT_TOOLS_WIN_TOOLCHAIN=0
        export GYP_MSVS_VERSION=2022
        # Chromium's default toolchain probes unneeded x86 MSVC and reruns
        # vcvarsall. Reuse the native x64 environment activated by conda-forge.
        git apply "$RECIPE_DIR/gn-windows-toolchain.patch"
        printf '%s\n' "${SOURCE_DATE_EPOCH:-1755561600}" > build/util/LASTCHANGE.committime
        gn_args="${gn_args/is_official_build=true/is_official_build=false}"
        gn_args="$gn_args angle_enable_null=false angle_enable_vulkan=false angle_build_vulkan_system_info=false angle_enable_gl=true"
        ;;
esac
# Use the build environment's interpreter (Windows does not provide python3.exe).
script_executable="$BUILD_PREFIX/bin/python"
if [[ "$target_platform" == win-* ]]; then
    script_executable="$BUILD_PREFIX/python.exe"
fi
gn gen out --script-executable="$script_executable" --args="$gn_args"
ninja -C out -j "$CPU_COUNT" libEGL libGLESv2

install_prefix="$PREFIX"
if [[ "$target_platform" == win-* ]]; then
    install_prefix="$LIBRARY_PREFIX"
fi
mkdir -p "$install_prefix/lib" "$install_prefix/include/angle" "$install_prefix/share/unofficial-angle" "$PREFIX/lib/pkgconfig"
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
cat > "$PREFIX/lib/pkgconfig/angle.pc" <<'PC'
prefix=${pcfiledir}/../..
libdir=${prefix}/lib
includedir=${prefix}/include/angle
Name: angle
Description: OpenGL ES implementation
Version: 7258
Libs: -L${libdir} -lEGL_angle -lGLESv2_angle
Cflags: -I${includedir}
PC
if [[ "$target_platform" == linux-* ]]; then
# Preserve the license notices of the system header/source components compiled into ANGLE.
sed '/^#ifndef /,$d' "$PREFIX/include/vma/vk_mem_alloc.h" > LICENSE.vma
sed -n '/^ \* Copyright (c) /,$p' "$PREFIX/include/volk.h" > LICENSE.volk
fi
