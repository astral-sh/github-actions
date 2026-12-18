# Rewrite release changelog

Run this action after generating and committing the release files and before
pushing the branch for review. Codex reads the project checkout and returns a
replacement for its newest changelog section. The action checks the version and
date, applies the replacement, and commits any change as `Rewrite changelog`
using the caller's Git identity.

Use an Ubuntu runner with Bash, Git, uv, Node.js, and npm on `PATH`. Codex Action
skips `actions/setup-node` in OIDC jobs. We recommend Node.js 24 for the required
`--disable-sigusr1` flag and `process.execve()` support.

Check out the caller repository with full history at the workspace root,
including any submodules that the prompt needs to inspect. Set
`persist-credentials: false` on the checkout.

Run the rewrite in a dedicated reusable workflow with the `automations`
environment, read-only repository access and `id-token: write` for OpenAI.
Grant `id-token: write` on the caller job too. Declare and pass the two OpenAI
secrets shown below at the `workflow_call` boundary.

A composite action shares its job's identity. Keep the reusable workflow out of
STS policies so no step or post-action in the job can obtain a write token.
Pass the prepared commits to a separate job in the STS-authorized caller for
the token exchange and push.

```yaml
- uses: astral-sh/github-actions/rewrite-changelog@<commit-sha>
  with:
    prompt-file: agents/prompts/editorialize-changelog.md
    identity-provider-id: ${{ secrets.OPENAI_IDENTITY_PROVIDER_ID }}
    service-account-id: ${{ secrets.OPENAI_SERVICE_ACCOUNT_ID }}
```

The action prefixes its [base prompt](base-prompt.md) with the release version
from `uv version --short`. Set the optional `prompt-file` to append
project-specific editorial guidance from a path relative to the workspace root.
The base prompt defines the replacement section and its required heading and date.

The optional `model`, `effort`, and `codex-version` inputs default to
`gpt-6.2-sol`, `high`, and `0.172.0`. Choose an effort supported by the model
and a CLI version compatible with the pinned Codex Action. The `codex-version`
input selects the version of both the CLI and the Responses API proxy.

The action uses read-only Codex permissions and uploads the session as a workflow
artifact.
