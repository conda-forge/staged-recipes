#!/usr/bin/env bash
set -euo pipefail

cargo auditable install --locked --no-track --bins --root "$PREFIX" --path .

mkdir -p \
  "$PREFIX/share/bash-completion/completions" \
  "$PREFIX/share/zsh/site-functions" \
  "$PREFIX/share/fish/vendor_completions.d" \
  "$PREFIX/share/man/man1"

"$PREFIX/bin/ak" completion bash > "$PREFIX/share/bash-completion/completions/ak"
"$PREFIX/bin/ak" completion zsh > "$PREFIX/share/zsh/site-functions/_ak"
"$PREFIX/bin/ak" completion fish > "$PREFIX/share/fish/vendor_completions.d/ak.fish"
"$PREFIX/bin/ak" man-pages "$PREFIX/share/man/man1"

cargo-bundle-licenses --format yaml --output ./THIRDPARTY.yml
