#!/usr/bin/env bash
# Checks a project that uses the installed library, and that a wrong proof is refused.
set -euxo pipefail

export ANTT_CACHE_DIR=$PWD/cache
mkdir -p project/src
# A project file takes relative paths only.
ln -s "$CONDA_PREFIX/share/antt/lib" project/lib
echo '{"name": "example", "mounts": {"std": "lib"}}' > project/antt-project.json

cat > project/src/Lib.antt <<'EOF'
from std.Nat use suc, zero, ◌+◌
from std.Path use refl, ◌≡◌

pub two : suc zero + suc zero ≡ suc (suc zero)
two = refl
EOF
antt check project/src

sed 's/≡ suc (suc zero)/≡ suc zero/' project/src/Lib.antt > wrong
mv wrong project/src/Lib.antt
if antt check project/src; then
  echo "a wrong proof was accepted" >&2
  exit 1
fi
