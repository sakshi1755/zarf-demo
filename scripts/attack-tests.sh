#!/usr/bin/env bash
# Proves that verification fails for the right reason when something is wrong.
# Usage: scripts/attack-tests.sh PACKAGE OWNER/REPO TAG
set -euo pipefail

pkg=$(realpath "$1") repo=$2 tag=$3
name=$(basename "$pkg")
here=$(cd "$(dirname "$0")" && pwd)
zarf_bin=$(command -v zarf)
work=$(mktemp -d)
trap 'sudo rm -rf "$work"' EXIT
identity="https://github.com/${repo}/.github/workflows/release.yml@refs/tags/${tag}"
issuer="https://token.actions.githubusercontent.com"

# expect_fail "label" "expected text in the output" command...
expect_fail() {
  local label=$1 reason=$2 out
  shift 2
  if out=$("$@" 2>&1); then
    echo "$out"; echo "FAIL: '$label' was accepted"; exit 1
  fi
  echo "$out"
  grep -qiE "$reason" <<<"$out" || { echo "FAIL: '$label' was rejected for an unexpected reason"; exit 1; }
  echo "PASS: $label"
}

unpack() { mkdir -p "$work/$1/x"; zstd -dqc "$pkg" | tar -x -C "$work/$1/x"; }
repack() { (cd "$work/$1/x" && tar -cf - -- *) | zstd -q -o "$work/$1/$name"; }
verify() { bash "$here/verify.sh" "$1" "$repo" "$tag"; }

echo "== Control: unpack and repack with no change must still pass"
unpack control; repack control
verify "$work/control/$name"

echo "== Offline: verify inside an empty network namespace"
expect_fail "the namespace really has no network" "resolve|connect|network" \
  sudo unshare -n curl -sS --max-time 10 https://rekor.sigstore.dev
sudo unshare -n env HOME="$work/empty-home" "$zarf_bin" package verify "$pkg" \
  --certificate-identity "$identity" --certificate-oidc-issuer "$issuer"
echo "PASS: offline verification"

echo "== Wrong signer identity"
expect_fail "another tag's identity" "signature verification failed" \
  bash "$here/verify.sh" "$pkg" "$repo" v0.0.0-wrong

echo "== No identity given"
expect_fail "verify without an identity" "certificate-identity" \
  zarf package verify "$pkg"

echo "== Extra file added to the package"
unpack extra; echo "not from the release" > "$work/extra/x/extra.txt"; repack extra
expect_fail "extra file" "additional files" verify "$work/extra/$name"

echo "== Signed metadata edited"
unpack meta; sed -i 's/Small web app/Changed web app/' "$work/meta/x/zarf.yaml"; repack meta
expect_fail "edited zarf.yaml" "signature verification failed" verify "$work/meta/$name"

echo "== Signature stripped and package marked unsigned"
unpack strip
rm "$work/strip/x/zarf.bundle.sig"
sed -i 's/signed: true/signed: false/' "$work/strip/x/zarf.yaml"
repack strip
expect_fail "stripped signature" "not signed" verify "$work/strip/$name"

echo "== Consumer trap: the default mode only warns when no identity is given"
out=$(zarf package inspect sbom "$pkg" --output "$work/sbom" 2>&1)
echo "$out"
grep -q "package signature not verified; continuing" <<<"$out" \
  || { echo "FAIL: expected a warning from the default 'if-possible' mode"; exit 1; }
echo "CONFIRMED: without an identity the command succeeds with only a warning"
