#!/usr/bin/env bash
# Consumer-side verification of a release of this project.
# Usage: scripts/verify.sh PACKAGE OWNER/REPO TAG
set -euo pipefail

pkg=$1 repo=$2 tag=$3
# Trust exactly one workflow at exactly one tag. No wildcards.
identity="https://github.com/${repo}/.github/workflows/release.yml@refs/tags/${tag}"
issuer="https://token.actions.githubusercontent.com"

zarf package verify "$pkg" \
  --certificate-identity "$identity" \
  --certificate-oidc-issuer "$issuer"
