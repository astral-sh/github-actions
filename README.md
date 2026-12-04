# Astral GitHub Actions

Shared GitHub Actions for Astral projects.

- [Simple token service](simple-token-service/): exchange GitHub Actions OIDC tokens
  for scoped GitHub App installation tokens.
- [Key-value store](key-value-store/): share workflow state within a GitHub Actions
  OIDC namespace.
- [AI policy](ai-policy/): post the AI policy reminder and optionally close an
  issue or pull request.
- [Rust workspace cache](rust-workspace-cache/): cache workspace crates and prune
  superseded artifacts before saving.
- [Cargo dependency cooldowns](cargo-cooldowns/): enforce a minimum age for
  crates.io dependencies in tracked Cargo lockfiles.
- [Rewrite release changelog](rewrite-changelog/): editorialize and commit the
  latest release notes.
- [Create release pull request](create-release-pr/): commit prepared release files
  and create or update a pull request.
- [Release smoke test](release-smoke-test/): test release artifacts in disposable containers.
- [Upload to R2](upload-r2/): publish local files to Cloudflare R2.
- [PR security review](security-pr-review/): review pull requests with Codex Security.
- [PR review helpers](pull-request-review/): check out review revisions, format findings, and publish comments.
- [Plan release signing](plan-release-signing/README.md): derive native
  verification matrices and artifact declarations from cargo-dist targets.
- [Prepare release signing inputs](prepare-release-signing/README.md): extract
  executables and check that wheels and GitHub archives agree.
- [macOS signing](sign-macos/README.md): Azure authentication, signing, and notarization.
- [Windows signing](sign-windows/README.md): Azure authentication, signing, and
  publisher and timestamp verification.
- [Assemble signed releases](assemble-signed-release/README.md): inject signed
  executables into wheels and GitHub archives, updating records and checksums.
- [Verify signed releases](verify-release/README.md): check packaged bytes and
  signatures on native runners.
- [Verify packaged binaries](verify-binaries/README.md): use the same native
  checks with a project's own archive adapter.

The caller supplies package executable inventories, release approval, artifact
transfers, and project-specific smoke tests. Use the same pinned commit for all
actions in a release.

## Pre-commit mirrors

The [pre-commit mirror workflow](.github/workflows/pre-commit-mirror.yml)
publishes one version per dispatch from `main` in `astral-sh/<package>-pre-commit`.
Pass `package` and optionally `version`. The caller grants `contents: write` and
`pull-requests: write`. Repository settings must allow Actions to open PRs
and the branch rules must allow the bot to squash-merge its PR.

The caller's `mirror.py` reads `MIRROR_VERSION` or discovers a new version on
PyPI. It skips versions already mirrored and rejects multiple pending versions.
It updates tracked files, verifies the pin and writes `version=<version>` to
`GITHUB_OUTPUT`. Leave the changes uncommitted for `create-release-pr`.

If tagging or publication fails after the merge, choose **Re-run failed jobs**
to reuse the saved squash commit. A fresh dispatch would skip the updated pin.
If `main` has moved or the tag points elsewhere, inspect the merged PR and
tag before recovering the release manually.

## Releases

This repository uses CalVer tags: `YYYY.MM.DD.0` for the first release on a date,
then `YYYY.MM.DD.1`, `YYYY.MM.DD.2`, etc. There is no `v` prefix. Use the
same tag's full commit SHA for every action in a caller's release workflow.

To release:

1. Run **Prepare release** on the default branch. Leave `version` blank to use
   today's UTC date and the next available generation, or enter `YYYY.MM.DD.N`.
   It opens or updates `release/<version>` using `create-release-pr`.
2. Review and merge that PR.
3. Run **Release** on the default branch. Leave `version` blank to release
   the prepared version, or enter it explicitly as a check. The workflow
   refuses an existing tag, tags its exact commit, and creates a GitHub release
   with generated notes.
