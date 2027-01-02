#!/usr/bin/env bash
set -euxo pipefail

mkdir -p \
  "${PREFIX}/bin" \
  "${PREFIX}/share/man/man1" \
  "${PREFIX}/share/info" \
  "${PREFIX}/share/bash-completion/completions"

install -m 755 hledger hledger-ui hledger-web "${PREFIX}/bin/"
install -m 644 hledger.1 hledger-ui.1 hledger-web.1 "${PREFIX}/share/man/man1/"
install -m 644 hledger.info hledger-ui.info hledger-web.info "${PREFIX}/share/info/"
install -m 644 hledger-completion.bash "${PREFIX}/share/bash-completion/completions/hledger"
