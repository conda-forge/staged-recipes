set -euxo pipefail

# Build from an allowlist: upstream also distributes prebuilt tools and libraries.
tar -xzf "odin-$ODIN_RELEASE.tar.gz" --strip-components=1 --wildcards --no-wildcards-match-slash \
    --exclude="Odin-dev-$ODIN_RELEASE/src/utf8proc" \
    --exclude="Odin-dev-$ODIN_RELEASE/vendor/sdl*/sdl*_vulkan.odin" \
    "Odin-dev-$ODIN_RELEASE"/{LICENSE,src,base,core,build_odin.sh,vendor/sdl{2,3}/LICENSE.txt} \
    "Odin-dev-$ODIN_RELEASE"/vendor/{sdl2,sdl3}/'*.odin'
# LibTomMath uses Odin's arena allocator; utf8proc has a public shared ABI.
sed -i.bak 's|"utf8proc/utf8proc.c"|<utf8proc.h>|' src/unicode.cpp
export LDFLAGS="${LDFLAGS:-} -lutf8proc"
export LLVM_CONFIG="$PREFIX/bin/llvm-config"
# Archive builds otherwise report the month of the build instead of the release.
sed -i.bak "s/^\([[:space:]]*\)GIT_DATE=\$(date .*$/\1GIT_DATE=$ODIN_RELEASE/" build_odin.sh
if [[ "$target_platform" == linux-* ]]; then
    export CXX=clang++
fi
sh build_odin.sh release

root="$PREFIX/libexec/odin"
mkdir -p "$PREFIX/bin" "$root/vendor/"{sdl2,sdl3}
cp odin "$root/"
cp -R base core "$root/"
ln -s ../libexec/odin/odin "$PREFIX/bin/odin"

# SDL2 repeats its foreign import in each file. Attach the search paths to
# every declaration so they apply whichever SDL procedure is used first.
for binding in sdl2 sdl3; do
    cp vendor/"$binding"/*.odin "$root/vendor/$binding/"
    sed "s/@binding@/$binding/" "$RECIPE_DIR/conda.odin.in" > "$root/vendor/$binding/conda.odin"
done
sed -i.bak 's|@(ignore_duplicates)|@(ignore_duplicates, extra_linker_flags=conda_flags) // conda-forge|' \
    "$root"/vendor/sdl2/*.odin
sed -i.bak '/system:SDL3/s|@(export)|@(export, extra_linker_flags=conda_flags)|' \
    "$root/vendor/sdl3/sdl3__foreign.odin"
rm "$root"/vendor/sdl{2,3}/*.bak
