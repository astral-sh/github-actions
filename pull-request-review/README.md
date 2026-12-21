# Pull request review helpers

Review workflows own their prompts, output schemas, repository setup, and
completion criteria.

## Checking out review revisions

Use `astral-sh/github-actions/pull-request-review/checkout@<commit-sha>` in a
`pull_request` job with `contents: read` and the GitHub CLI installed. The
action leaves the workflow revision checked out by default. For privileged
setup, pass a trusted revision in `ref`, such as the caller's default branch.
Once configuration is saved, the caller can switch to the event's head SHA.

The action fetches commit ancestry for the event's base and head with
`--filter=tree:0`, then downloads the complete trees for both tips and their
merge base. The review can diff these revisions and read unchanged files
without fetching more objects. Other historical file contents, branches, and
tags may be unavailable. Git credentials are not persisted.

## Preparing findings

Check out `pull-request-review` at a pinned commit and install uv, then run
`bash pull-request-review/scripts/prepare.sh` in a separate job from the review.
Set `REVIEW_RESULT` to the review JSON and `HEAD_SHA` to the reviewed commit.
The script writes a `result` step output containing GitHub comment payloads by
default. To publish a single Markdown report, see
[Pull request artifacts](#pull-request-artifacts).

Reviews provide a `findings` array. Each finding has a `title`, `body`, `priority`,
and `code_location` with a repository-relative path, diff side, and line range.
Additional review-specific fields are ignored by the formatter. Each review
defines its own complete output schema.

## Publishing findings

Run `bash pull-request-review/scripts/publish.sh` in a separate publishing job
with the following environment variables.

- `REVIEW_RESULT`: the `result` output from the preparation step.
- `HEAD_SHA`: the reviewed commit.
- `PULL_REQUEST_NUMBER`: the pull request to review.
- `GITHUB_REPOSITORY`: the target repository.
- `GH_TOKEN`: a token with `pull_requests: write` access to that repository.

The publisher skips reviews of outdated commits and posts one inline comment per
finding by default. Check out only the pinned helper implementation in the
publishing job. Keep token acquisition and event authorization in the calling
workflow so the token service can authorize that workflow's identity.

The helpers use the standard GitHub Actions `RUNNER_TEMP` and `GITHUB_OUTPUT`
environment variables.

## Pull request artifacts

To publish a [pull request artifact](https://docs.github.com/en/pull-requests/reference/pull-request-artifacts),
set `REVIEW_ARTIFACT_NAME` to the same name in both jobs. Choose the name in the
calling workflow, for example `code-quality-review`. Leave it empty or unset to
keep posting inline comments.

For artifacts, pass the merge base used for the review as `MERGE_BASE` to
`prepare.sh`. The formatter uses `GITHUB_SERVER_URL` and `GITHUB_REPOSITORY` to
link each finding to the reviewed commit or, for removed lines, the merge base.
It puts each permalink on its own line so GitHub can show a code preview.

Each publication replaces the previous report by the same author under that
name. Include all outstanding findings and run the publishing job even if the
review finds none. A clean review replaces the report with “No actionable findings.”
