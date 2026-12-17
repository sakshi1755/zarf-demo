# zarf-demo

A small web app released in a way a user can check: a Zarf package with a
keyless signature, an SBOM and build provenance, verified and deployed to a
Kubernetes cluster that has no internet access.

## What the pipeline does

| Job | What it shows |
| --- | --- |
| `build` | Tests, builds, packages with Zarf (SBOM included), signs with the workflow's OIDC identity, records provenance |
| `attack-tests` | Verification passes offline and fails for tampering, a wrong identity or a removed signature |
| `offline-deploy` | Cuts a kind cluster off the internet, verifies the Zarf init package and the app, deploys both |
| `publish` | Publishes the GitHub release only after the two jobs above pass |
| `verify-published` | Downloads the published release and verifies it as a user would |

## Results

[The v1.0.0 run](https://github.com/sakshi1755/zarf-demo/actions/runs/50051508986)
passed the whole pipeline in 3m 37s with Zarf v1.1.1.

| Test | Result |
| --- | --- |
| Package unpacked and repacked without changes | Accepted |
| Verification with no network | Accepted |
| Wrong signer identity | Rejected |
| No signer identity given | Rejected |
| Extra file added | Rejected |
| `zarf.yaml` edited | Rejected |
| Signature removed and package marked unsigned | Rejected |
| Deploy to a cluster cut off from the internet | App answered |
| Published release downloaded again | Checksum, signature and provenance verified |

## What Zarf said for each attack

| Attack | Error (shortened) |
| --- | --- |
| Wrong identity | `no matching CertificateIdentity found` |
| No identity | `provide --certificate-identity + --certificate-oidc-issuer to verify` |
| Extra file | `package contains additional files not present in the checksum` |
| Edited `zarf.yaml` | `invalid signature when validating ASN.1 encoded signature` |
| Signature removed | `verification material was provided but the package is not signed` |

## Insights

- **Always give the expected identity.** In the default `if-possible` mode,
  `zarf package inspect sbom` on a signed package with no identity only warned
  and continued. On deploy, also use `--verify=always`.
- **Different checks catch different attacks.** The checksum list catches an
  added file. The signature catches an edit to `zarf.yaml`, which holds the
  checksum of that list. A removed signature is caught because the user states
  who should have signed the package.
- **Negative tests need a control.** An unchanged, repacked package must pass.
  Otherwise a rejection could come from the repacking and not from the attack.
- **Check why something failed.** Each rejection test also checks the error
  message.
- **Offline has two parts.** Verifying without a network and deploying to a
  disconnected cluster are tested separately.

## Run it

Push a tag that matches `metadata.version` in `zarf.yaml`:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The signature is recorded in the public Rekor transparency log, including the
repository and workflow name.

## Verify the release yourself

Needs Zarf v1.1.1 or later. Download the package from the release, then run:

```bash
bash scripts/verify.sh zarf-package-secure-demo-amd64-1.0.0.tar.zst sakshi1755/zarf-demo v1.0.0
```

## Trust decisions

- The expected identity is one exact workflow file at one exact tag. A loose
  pattern would also accept signatures from other workflows or branches.
- Actions are pinned to commit SHAs.

## Signature, SBOM and provenance

- **Signature:** this identity signed the package and it has not changed.
- **SBOM:** what is inside the package.
- **Provenance:** which commit and workflow built it.

## Limits

- The air gap covers the cluster node. The CI runner that runs Zarf stays
  online, apart from the offline verification step.
- Offline verification uses the Sigstore trusted root built into the Zarf
  binary. It has to be refreshed after a Sigstore key rotation.
- Provenance is verified online only. Verifying it offline is the next step.
- The Zarf binary and `kind` are trusted as downloaded.
- amd64 only.