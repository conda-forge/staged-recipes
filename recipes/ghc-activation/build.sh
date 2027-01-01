set -euxo pipefail

# GHC_TRIPLE (from recipe.yaml) is the TARGET triple; equals the host triple when native.
# HADDOCK is not set: no conda-forge ghc ships a plain bin/haddock (only haddock-ghc-<ver>).
mkdir -p "${PREFIX}/etc/conda/env_vars.d"
cat > "${PREFIX}/etc/conda/env_vars.d/${PKG_NAME}.json" <<EOF
{
  "GHC": "${GHC_TRIPLE}-ghc",
  "GHC_PKG": "${GHC_TRIPLE}-ghc-pkg",
  "HSC2HS": "${GHC_TRIPLE}-hsc2hs",
  "CONDA_GHC_COMPILER": "1"
}
EOF
