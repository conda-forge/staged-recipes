set -euo pipefail

python "$RECIPE_DIR/prepare.py"

if [[ "$target_platform" == win-64 ]]; then
    # Upstream build.bat also builds vendor libraries and links its own LLVM-C.
    cl -nologo -O2 -MD -Oi -TP -fp:precise -GR- -GF -utf-8 -DNO_ARRAY_BOUNDS_CHECK \
        "-I$LIBRARY_INC" src/main.cpp src/libtommath.cpp "-Fe$LIBRARY_BIN/odin.exe" \
        -link -incremental:no -opt:ref -subsystem:console "-libpath:$LIBRARY_LIB" \
        kernel32.lib Synchronization.lib LLVM-C.lib utf8proc.lib
else
    export LLVM_CONFIG="$PREFIX/bin/llvm-config"
    export LDFLAGS="${LDFLAGS:-} -lutf8proc"
    if [[ "$target_platform" == linux-* ]]; then
        export CXX=clang++
    fi
    sh build_odin.sh release
    cp odin "$PREFIX/libexec/odin/"
    ln -s ../libexec/odin/odin "$PREFIX/bin/odin"
fi
