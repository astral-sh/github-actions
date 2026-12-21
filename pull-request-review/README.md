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
The `result` step output contains inline comments or a pull request artifact.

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

The publisher checks the pull request head before posting. Check out only the
pinned helper implementation in the publishing job. Keep token acquisition and
event authorization in the calling workflow so the token service can authorize
that workflow's identity.

## Pull request artifacts

By default, the publisher posts one inline comment per finding. To publish a
[Markdown artifact](https://docs.github.com/en/pull-requests/reference/pull-request-artifacts),
set `REVIEW_ARTIFACT_NAME` in both jobs and pass `MERGE_BASE` to `prepare.sh`.
The formatter links to the reviewed commit for added lines and the merge base
for removed lines.

Each report replaces the previous one. Include all outstanding findings and
publish clean reviews too, so resolved findings disappear.
