bun install --frozen-lockfile

# Build natively with conda's Rust, without Tauri's rustup target check.
unset CARGO_BUILD_TARGET
# transcribe-cpp needs its link manifest in Cargo's OUT_DIR, not the host prefix.
unset CMAKE_ARGS
export CARGO_PROFILE_RELEASE_STRIP=symbols

case "$target_platform" in
    osx-*)
        export HANDY_FORCE_AI_STUB=1
        # ggml-metal uses std::unique_ptr without including <memory> on newer libc++.
        export CXXFLAGS="${CXXFLAGS} -include memory"
        bun run tauri build --bundles app \
            --config '{"bundle":{"createUpdaterArtifacts":false}}' -- --locked

        mkdir -p "$PREFIX/Applications" "$PREFIX/bin" "$PREFIX/Menu"
        cp -R src-tauri/target/release/bundle/macos/Handy.app "$PREFIX/Applications/"
        ln -s ../Applications/Handy.app/Contents/MacOS/handy "$PREFIX/bin/handy"
        cp src-tauri/icons/icon.icns "$PREFIX/Menu/handy.icns"
        ;;
    win-64)
        # SPIRV-Headers installs under share/; the Vulkan SDK uses Library/.
        export VULKAN_SDK="$BUILD_PREFIX/Library"
        export CMAKE_PREFIX_PATH="$BUILD_PREFIX;$VULKAN_SDK"
        bun run tauri build --no-bundle -- --locked

        # Tauri resolves resources relative to handy.exe. Keep the loadable
        # ggml backends beside it, out of the shared Library/bin directory.
        app="$PREFIX/Applications/Handy"
        cmake -E make_directory "$app" "$LIBRARY_BIN" "$PREFIX/Menu"
        cmake -E copy src-tauri/target/release/handy.exe "$app/handy.exe"
        cmake -E copy_directory src-tauri/transcribe-libs "$app"
        cmake -E copy_directory src-tauri/resources "$app/resources"
        cmake -E copy src-tauri/icons/icon.ico "$PREFIX/Menu/handy.ico"
        printf '%s\r\n' '@"%~dp0..\..\Applications\Handy\handy.exe" %*' > "$LIBRARY_BIN/handy.cmd"
        ;;
esac

cmake -E copy "$RECIPE_DIR/Menu/handy.json" "$PREFIX/Menu/handy.json"
(cd src-tauri && cargo-bundle-licenses --format yaml --output ../THIRDPARTY.yml)
node "$RECIPE_DIR/licenses.cjs"
