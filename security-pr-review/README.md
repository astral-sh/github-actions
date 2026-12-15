# PR security review

Review a pull request with Codex Security, check that every changed path was
reviewed, and prepare and publish inline findings.

The reusable workflow is
[`pull-request-security-review.yml`](../.github/workflows/pull-request-security-review.yml).
It loads its helpers from its own repository and commit, then checks out the
caller's repository to review the pull request.

The prompt, schema, plugin setup, and path coverage checks live here. Formatting
and publishing findings use the shared [pull request review helpers](../pull-request-review/).

## Usage

Pin the workflow to a full commit SHA and restrict the caller to same-repository
pull requests. The [Codex job](../.github/workflows/codex-pull-request-security-review.yml)
checks the event and head repository again before it can request an OIDC token.
Setup uses the caller's default branch, including for stacked pull requests.
The review itself runs on the PR head.

```yaml
jobs:
  security-review:
    if: github.event_name == 'pull_request' && github.event.pull_request.head.repo.full_name == github.repository
    uses: astral-sh/github-actions/.github/workflows/pull-request-security-review.yml@<commit-sha>
    with:
      setup: uv-sync-dev
    permissions:
      contents: read
      issues: read
      pull-requests: read
      id-token: write
```

Configure secrets directly on the two job environments in the caller repository.
The caller does not need to forward secrets.

- `security-automations` supplies `OPENAI_IDENTITY_PROVIDER_ID` and
  `OPENAI_SERVICE_ACCOUNT_ID` for GitHub OIDC. The reviewer uses GPT-6.3 Astra
  with the project's [default Daybreak program](https://developers.openai.com/api/docs/guides/daybreak).
  There is no API key fallback.
- `automations` supplies `STS_API_URL` for publishing comments.

The environment limits who can authenticate to OpenAI. The workflow still
uploads the Codex session and posts findings to the PR. Treat logs, sessions
and comments on public repositories as public.

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `threat-models` | No | `agents/references` | Threat model directory in the caller's repository. |
| `setup` | No | Empty | `uv-sync-dev` installs locked development tools. `uv-sync-workspace` installs all workspace packages from the frozen lockfile. |
| `use-depot` | No | `false` | Use Depot for review and Astral's larger GitHub runners for the helper jobs. |

The `result` output contains the structured review. The `comments` output contains
the prepared GitHub comment payloads.

## Workload identity and publishing

Authorize the exact reviewer revision on the OpenAI mapping. Match the
`astral-sh/security-automations` audience, caller CI workflow, repository
and owner IDs, `pull_request` event and `security-automations` environment.
Match `job_workflow_sha` to the full commit SHA and `job_workflow_ref` to
the corresponding pinned workflow.

```text
astral-sh/github-actions/.github/workflows/codex-pull-request-security-review.yml@<commit-sha>
```

Keep the reviewer outside the token service policy. Both jobs can request
OIDC tokens, so each service must check the identity of its own workflow.

The publishing job obtains a `pull_requests: write` token from the caller's token
service. Astral's secure token service supports cross-repository reusable
workflows; the target repository's policy must authorize the caller and the exact
workflow identity, including the same commit SHA used by the caller:

```text
astral-sh/github-actions/.github/workflows/pull-request-security-review.yml@<commit-sha>
```
