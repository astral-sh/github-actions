# Fast-forward main

Advance an existing `main` branch in a downstream repository to a specific
commit on the public source's `main`. For a GitHub fork that should follow
its upstream at the time of the run, use [sync-fork](../sync-fork/).

This action requires Linux, Bash, Git, and the GitHub CLI. It clones public
`main` anonymously into a temporary bare repository and uses the scoped token
to read only the destination's `main` ref. It checks both commits against
public history and skips the push if the destination already contains the
requested commit. A missing or divergent destination branch fails the job.

The action checks that the update is a fast-forward and uses an explicit Git
lease to prevent overwriting a concurrent update or recreating a deleted
branch. It suppresses destination Git diagnostics to keep private refs out of
workflow logs.

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `source-repository` | No | `github.repository` | Public GitHub repository in `owner/name` form. |
| `source-sha` | No | `github.sha` | Full lowercase commit SHA on public `main`. |
| `destination-repository` | Yes | | Downstream repository in `owner/name` form with an existing `main`. |
| `token` | Yes | | GitHub App installation token scoped to the destination. Request `contents: write` and `workflows: write` to sync changes that touch workflow files. |

The caller controls triggers, job permissions, and token issuance. This
example uses the existing [token service](../simple-token-service/) and runs
only on the trusted source branch. Replace `<commit-sha>` with a full commit
SHA that contains both actions.

```yaml
name: Sync Ruff security mirror

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions: {}

concurrency:
  group: sync-ruff-security-main
  cancel-in-progress: false

jobs:
  sync:
    if: github.repository == 'astral-sh/ruff' && github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    environment:
      name: automations
      deployment: false
    permissions:
      id-token: write
    steps:
      - uses: astral-sh/github-actions/simple-token-service@<commit-sha>
        id: token
        with:
          exchange-url: ${{ secrets.STS_API_URL }}/exchange
          audience: ${{ secrets.STS_API_URL }}
          repository: astral-sh/ruff-security
          permissions: |
            contents: write
            workflows: write

      - uses: astral-sh/github-actions/fast-forward-main@<commit-sha>
        with:
          destination-repository: ${{ steps.token.outputs.repository }}
          token: ${{ steps.token.outputs.token }}
```
