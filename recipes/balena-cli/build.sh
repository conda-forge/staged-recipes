#!/bin/bash
set -euo pipefail

# Install all dependencies (including dev dependencies needed for the build).
# Install hooks are skipped so that nothing downloads prebuilt binaries; every
# native component is built from source below.
npm install --production=false --ignore-scripts 2>&1
# Run postinstall (applies patches)
node patches/apply-patches.js

# Drop every bundled prebuilt binary, so only artifacts built here are shipped.
find node_modules -type d -name prebuilds -prune -exec rm -rf {} +

# Rebuild native addons from source with the conda-forge toolchain.
# - usb links against conda-forge's libusb instead of its vendored copy.
# - lzma-native links against conda-forge's liblzma instead of its vendored xz.
# - The optional ssh2 crypto binding and cpu-features are not built: ssh2 falls
#   back to its pure JavaScript implementation when they are absent.
patch -p1 -d node_modules/lzma-native < "${RECIPE_DIR}/lzma-native-system-liblzma.patch"
rm -rf node_modules/lzma-native/deps

for native_module in drivelist mountutils bcrypt xxhash-addon lzma-native; do
	(
		cd "node_modules/${native_module}"
		node-gyp rebuild
	)
done
(
	# direct-io relies on assert() and refuses to load when built with NDEBUG
	cd node_modules/@ronomon/direct-io
	CPPFLAGS="${CPPFLAGS//-DNDEBUG/}" CFLAGS="${CFLAGS//-DNDEBUG/}" node-gyp rebuild
)
(
	cd node_modules/usb
	rm -rf libusb
	node-gyp rebuild --use_system_libusb=true
)

# Build the Go compose parser executable used by @balena/compose-parser
(
	cd node_modules/@balena/compose-parser
	export CGO_ENABLED=0
	go build -C lib -ldflags='-s -w' -o ../bin/balena-compose-parser
	# The module's own license (Apache-2.0) is the LICENSE file at the package root
	(cd lib && go-licenses save . --ignore balena-compose-parser --save_path "${SRC_DIR}/library_licenses/compose-parser")
)

# Build: generate the login pages, compile TypeScript and generate oclif manifest
npm run build:fast

# Remove dev dependencies after build
npm prune --production

# Remove raspberry pi firmware blobs
find node_modules -path '*/node-raspberrypi-usbboot/blobs' -type d -exec rm -rf {} + 2>/dev/null || true
# Remove prebuilt executables for macOS/Windows that are never used on Linux
find node_modules -path '*/denymount/bin' -type d -prune -exec rm -rf {} +
find node_modules -path '*/term-size/vendor' -type d -prune -exec rm -rf {} +
find node_modules -path '*/ssh2/util/pagent.exe' -delete
# Keep only the built addons, not the intermediate object files
find node_modules -path '*/build/Release/obj.target' -type d -prune -exec rm -rf {} +
find node_modules -path '*/build/Release/.deps' -type d -prune -exec rm -rf {} +

# Install the package into PREFIX
DEST="${PREFIX}/lib/balena-cli"
mkdir -p "${DEST}"
cp -r bin build node_modules package.json npm-shrinkwrap.json oclif.manifest.json "${DEST}/"
# Copy patches dir (needed for postinstall on future npm rebuild)
cp -r patches "${DEST}/"

# Create wrapper script
mkdir -p "${PREFIX}/bin"
cat > "${PREFIX}/bin/balena" << 'EOF'
#!/bin/bash
exec node "${CONDA_PREFIX}/lib/balena-cli/bin/run.js" "$@"
EOF
chmod +x "${PREFIX}/bin/balena"
