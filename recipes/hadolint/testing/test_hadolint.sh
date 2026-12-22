set -euxo pipefail

hadolint --version

# untagged FROM must trigger DL3006 and a non-zero exit
rc=0
hadolint testing/Dockerfile > hadolint.out 2>&1 || rc=$?
cat hadolint.out
if [[ "${rc}" -eq 0 ]]; then
  echo "expected non-zero exit from hadolint" >&2
  exit 1
fi
grep -q DL3006 hadolint.out
