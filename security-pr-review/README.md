# PR security review

Review a pull request with Codex Security, check that every changed path was
reviewed, and publish findings as inline comments or a pull request artifact.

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
    secrets:
      OPENAI_IDENTITY_PROVIDER_ID: ${{ secrets.OPENAI_IDENTITY_PROVIDER_ID }}
      OPENAI_SERVICE_ACCOUNT_ID: ${{ secrets.OPENAI_SERVICE_ACCOUNT_ID }}
      STS_API_URL: ${{ secrets.STS_API_URL }}
    with:
      setup: uv-sync-dev
    permissions:
      contents: read
      issues: read
      pull-requests: read
      id-token: write
```

Configure the secrets on the two job environments in the caller repository.
Pass all three names as shown above, [even when the secrets exist only in an environment](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows#using-inputs-and-secrets-in-a-reusable-workflow).
The shared workflow forwards only the two OpenAI IDs to the nested reviewer.

- `security-automations` supplies `OPENAI_IDENTITY_PROVIDER_ID` and
  `OPENAI_SERVICE_ACCOUNT_ID` for GitHub OIDC. The reviewer explicitly requests
  [Daybreak Blue](https://developers.openai.com/api/docs/guides/daybreak) for
  GPT-6.3 Astra. The project must have access. There is no API key fallback.
- `automations` supplies `STS_API_URL` for publishing findings.

The environment limits who can authenticate to OpenAI. The workflow still
uploads the Codex session and posts findings to the PR. Treat logs, sessions
and review reports on public repositories as public.

| Input | Required | Default | Description |
| --- | --- | --- | --- |
| `threat-models` | No | `agents/references` | Threat model directory in the caller's repository. |
| `setup` | No | Empty | `uv-sync-dev` installs locked development tools. `uv-sync-workspace` installs all workspace packages from the frozen lockfile. |
| `use-depot` | No | `false` | Use Depot for review and Astral's larger GitHub runners for the helper jobs. |
| `publish-artifact` | No | `false` | Publish a single Markdown artifact named `Astral security review` instead of inline comments. |

The `result` output contains the structured review. The `comments` output contains
the prepared GitHub comment payloads and is empty when `publish-artifact` is true.

The caller can set `publish-artifact` to a boolean expression to opt in selected
pull requests. The reviewer rechecks outstanding findings from the previous
artifact by `astral-automations-bot[bot]`. The report links to the reviewed
commit for added lines and the merge base for removed lines.

## Workload identity and publishing

Astral manages enrollment through the `openai_security_automations` repository
property. It defaults to false and requires organization-level permission to
change. The general `openai_automations` property does not grant security
review access.

The OpenAI provider checks the `astral-sh/security-automations` audience.
The mapping requires Astral's `repository_owner_id`, the `security-automations`
environment, and the [GitHub OIDC claim](https://docs.github.com/en/actions/reference/security/oidc#including-repository-custom-properties-in-oidc-tokens)
`repo_property_openai_security_automations` set to the string `"true"`.
Any job that can obtain a matching token can use the project. Updating the
workflow SHA requires no change to the OpenAI mapping.

Keep the nested Codex workflow outside the GitHub token service policy.

The publishing job obtains a `pull_requests: write` token from the caller's token
service. Astral's secure token service supports cross-repository reusable
workflows; the target repository's policy must authorize the caller and the exact
workflow identity, including the same commit SHA used by the caller:

```text
astral-sh/github-actions/.github/workflows/pull-request-security-review.yml@<commit-sha>
```

Before enabling artifacts, authorize the pinned publisher in the policy on
the caller's default branch. Even a clean review needs a write token to replace
the previous report.
