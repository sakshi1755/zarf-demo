# zarf-demo

A small web app released the way a consumer can check: a Zarf package with a
keyless signature, an SBOM and build provenance, verified and deployed in a
cluster that has no internet access.

## What the pipeline does

| Job | What it shows |
| --- | --- |
| `build` | Tests, builds, packages with Zarf (SBOM included), signs with the workflow's OIDC identity, records provenance |
| `attack-tests` | Verification passes offline and fails for tampering, a wrong identity or a stripped signature |
| `offline-deploy` | Cuts a kind cluster off the internet, verifies the Zarf init package and the app, deploys both |
| `publish` | Publishes the GitHub release only after the two jobs above pass |
| `verify-published` | Downloads the published release and verifies it as a consumer would |

## Run it

Push a tag that matches `metadata.version` in `zarf.yaml`:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The signature is recorded in the public Rekor transparency log, including the
repository and workflow name.

## Verify a release yourself

Needs Zarf v1.1.1 or later.

```bash
bash scripts/verify.sh zarf-package-secure-demo-amd64-1.0.0.tar.zst sakshi1755/zarf-demo v1.0.0
```

## Trust decisions

- The expected identity is one exact workflow file at one exact tag. A loose
  pattern would also accept signatures from other workflows or branches.
- Always pass the identity and, on deploy, `--verify=always`. The default mode
  (`if-possible`) warns and continues when no identity is given.
- Actions are pinned to commit SHAs.

## Signature, SBOM and provenance

- **Signature:** the package was signed by this identity and has not changed.
- **SBOM:** what is inside the package.
- **Provenance:** which commit and workflow built it.

## Limits

- The air gap covers the cluster node. The CI runner that runs Zarf stays online,
  apart from the offline verification step, which has no network at all.
- Offline verification uses the Sigstore trusted root built into the Zarf binary.
  It has to be refreshed after a Sigstore key rotation.
- Provenance is verified online only. Verifying it offline is the next step.
- The Zarf binary and `kind` are trusted as downloaded. A real consumer should
  also verify the Zarf binary's checksum.
- amd64 only.
