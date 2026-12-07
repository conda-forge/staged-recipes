#!/bin/bash
set -euxo pipefail

# Verify that Secretive.zip was built by upstream's release workflow on GitHub
# Actions, using the SLSA build provenance attestation published by
# actions/attest. The attestation is public, so no GitHub token is needed.
digest="$(shasum -a 256 Secretive.zip | cut -d' ' -f1)"
curl -sSfL --retry 5 --retry-all-errors \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/maxgoedjen/secretive/attestations/sha256:${digest}" \
  -o attestations.json

python - <<'EOF'
import base64
import json

attestations = json.load(open("attestations.json"))["attestations"]
for attestation in attestations:
    bundle = attestation["bundle"]
    statement = json.loads(base64.b64decode(bundle["dsseEnvelope"]["payload"]))
    if statement["predicateType"] == "https://slsa.dev/provenance/v1":
        json.dump(bundle, open("provenance.sigstore.json", "w"))
        break
else:
    raise SystemExit("no SLSA provenance attestation found for Secretive.zip")
EOF

# --offline uses the Sigstore trust root embedded in sigstore-python; the
# transparency log inclusion proof is part of the bundle.
sigstore verify identity --offline \
  --bundle provenance.sigstore.json \
  --cert-identity "https://github.com/maxgoedjen/secretive/.github/workflows/release.yml@refs/tags/v${PKG_VERSION}" \
  --cert-oidc-issuer https://token.actions.githubusercontent.com \
  Secretive.zip

mkdir -p "${PREFIX}/Applications"
ditto -x -k Secretive.zip "${PREFIX}/Applications"
