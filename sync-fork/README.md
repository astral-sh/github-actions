# Sync fork

Update a GitHub fork's `main` branch with GitHub's
[Sync a fork branch API](https://docs.github.com/en/rest/branches/branches#sync-a-fork-branch-with-the-upstream-repository).
GitHub uses the fork's upstream when the request runs. If GitHub rejects the
sync, the action fails without attempting a direct push. For a standalone
repository that should advance to a specific public commit, use
[fast-forward-main](../fast-forward-main/).

The runner needs Bash and the GitHub CLI. No checkout is required.

| Input | Description |
| --- | --- |
| `destination-repository` | Required. GitHub fork in `owner/name` form. |
| `token` | Required. GitHub App installation token scoped to the fork. Request `contents: write` and `workflows: write` to sync changes that touch workflow files. |

The caller controls triggers, concurrency, and token issuance. These steps
use the [token service](../simple-token-service/) in uv's dev sync job, which
runs in the `automations` environment with `id-token: write`. Pin both actions
to the same release commit.

```yaml
- uses: astral-sh/github-actions/simple-token-service@<commit-sha>
  id: token
  with:
    exchange-url: ${{ secrets.STS_API_URL }}/exchange
    audience: ${{ secrets.STS_API_URL }}
    repository: astral-sh/uv-dev
    permissions: |
      contents: write
      workflows: write

- uses: astral-sh/github-actions/sync-fork@<commit-sha>
  with:
    destination-repository: ${{ steps.token.outputs.repository }}
    token: ${{ steps.token.outputs.token }}
```
