set -euo pipefail

# Only extract sources. The archive also contains prebuilt tools and libraries.
source_dir="Odin-dev-$ODIN_RELEASE"
bsdtar -xzf "odin-$ODIN_RELEASE.tar.gz" --strip-components=1 \
    --exclude '*/src/utf8proc' --exclude '*/src/llvm-c' \
    --exclude '*/vendor/sdl*/*/*' --exclude '*_vulkan.odin' \
    "$source_dir/LICENSE" "$source_dir/src" "$source_dir/base" "$source_dir/core" \
    "$source_dir/build_odin.sh" "$source_dir/vendor/sdl2/LICENSE.txt" \
    "$source_dir/vendor/sdl3/LICENSE.txt" "$source_dir/vendor/sdl2/*.odin" "$source_dir/vendor/sdl3/*.odin"

patches="$RECIPE_DIR/patches"
patch -p1 -F0 < "$patches/0001-use-system-libraries.patch"
patch -p1 -F0 < "$patches/0005-sdl3.patch"
# SDL2 repeats the same file-local import in every file except its two key tables.
for file in vendor/sdl2/*.odin; do
    case "$file" in
        *sdl_keycode.odin|*sdl_scancode.odin) continue ;;
    esac
    patch --batch -F0 --no-backup-if-mismatch "$file" < "$patches/0006-sdl2.patch"
done

if [[ "$target_platform" == win-64 ]]; then
    patch -p1 -F0 < "$patches/0002-windows-msvc.patch"
    patch -p1 -F0 < "$patches/0003-windows-root.patch"
    # Upstream build.bat also builds vendor libraries and links its own LLVM-C.
    printf '#define ODIN_VERSION_RAW "dev-%s"\n' "$ODIN_RELEASE" > version.h
    cmake -E make_directory "$LIBRARY_BIN"
    cl -nologo -O2 -MD -Oi -TP -fp:precise -GR- -GF -utf-8 -DNO_ARRAY_BOUNDS_CHECK \
        -FIversion.h "-I$LIBRARY_INC" src/main.cpp src/libtommath.cpp "-Fe$LIBRARY_BIN/odin.exe" \
        -link -incremental:no -opt:ref -subsystem:console "-libpath:$LIBRARY_LIB" \
        kernel32.lib Synchronization.lib LLVM-C.lib utf8proc.lib
    for collection in base core vendor; do
        cmake -E copy_directory "$collection" "$LIBRARY_PREFIX/libexec/odin/$collection"
    done
else
    patch -p1 -F0 < "$patches/0004-release-version.patch"
    export LLVM_CONFIG="$PREFIX/bin/llvm-config"
    export LDFLAGS="${LDFLAGS:-} -lutf8proc"
    if [[ "$target_platform" == linux-* ]]; then
        export CXX=clang++
    fi
    sh build_odin.sh release
    cp "$RECIPE_DIR/conda.odin" vendor/sdl2/
    mkdir -p "$PREFIX/bin" "$PREFIX/libexec/odin"
    cp -R odin base core vendor "$PREFIX/libexec/odin/"
    ln -s ../libexec/odin/odin "$PREFIX/bin/odin"
fi
