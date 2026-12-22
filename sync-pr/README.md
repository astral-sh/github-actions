# Sync pull request

Keep one pull request open for generated changes to the default branch.
Check out the default branch at the workspace root and stage the files the
action should commit. A shallow checkout is enough.

```yaml
jobs:
  sync:
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
    concurrency:
      group: sync-checksums
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          ref: ${{ github.event.repository.default_branch }}
          persist-credentials: false

      - run: ./scripts/update-checksums.sh
      - run: git add -- checksums.json

      - uses: astral-sh/github-actions/sync-pr@<commit-sha>
        with:
          branch: sync-checksums
          title: Update checksums
```

Reserve `branch` for this sync. The action uses `title` as the commit message
and the initial PR title. Set `body` or `draft: true` to customize new PRs.
The optional `labels` input takes a comma-separated list of existing labels,
such as `automated-pr,documentation`.
Reruns preserve edits to the PR title, body, labels, and draft status.
The `pull-request-url` output gives the URL of the new or existing PR.
It is empty if no PR remains open.

The action defaults to `github.token` and commits as `github-actions[bot]`.
The token needs write access to contents and pull requests. To use another
bot, pass its `token`, `bot-name`, and `bot-email`.

## Reruns

- If there are no staged changes against the default branch, the action
  deletes the sync branch to close the obsolete PR.
- If the staged tree matches the open PR, the action leaves it alone.
- Otherwise, the action replaces the sync commit with the staged changes.

By default, the action only updates or deletes a branch with an open PR from
the same repository. It checks that the bot authored and committed the tip
and that the branch still points to that commit when pushing. If the first
push succeeds but PR creation fails, open a PR from the sync branch or
delete the branch before rerunning.

Set `overwrite: true` only for branches the workflow can replace on every run.
With staged changes, the action force-pushes even if the branch has manual
commits, the same contents, or no open PR. With no staged changes, it can
delete the branch of an open PR even if someone edited it.
