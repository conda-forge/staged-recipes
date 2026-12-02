#!/usr/bin/env bash
set -euxo pipefail

# bin/fcm does `use lib "$FindBin::Bin/../lib"`, so bin/ and lib/ have to stay
# siblings. Install upstream's tree under libexec/fcm to keep Perl modules out
# of $PREFIX/lib, and expose it through a wrapper in bin/.
dest="${PREFIX}/libexec/fcm"
mkdir -p "${dest}" "${PREFIX}/bin"
cp -a bin lib etc "${dest}/"

# `fcm --version` reads its version from doc/etc/fcm-version.js. Install that
# one file and not the rest of the doc/ website.
mkdir -p "${dest}/doc/etc"
cp doc/etc/fcm-version.js "${dest}/doc/etc/"

# FindBin does not resolve symlinks for $Bin, so a symlink in $PREFIX/bin would
# look for lib/ in the wrong place. A wrapper that resolves its own directory
# works wherever the prefix ends up.
cat > "${PREFIX}/bin/fcm" <<'WRAP'
#!/bin/sh
here=$(cd "$(dirname "$0")" && pwd)
exec "${here}/../libexec/fcm/bin/fcm" "$@"
WRAP
chmod +x "${PREFIX}/bin/fcm"
