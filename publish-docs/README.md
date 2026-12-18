# Publish docs

After building `site/<project>`, replace that directory in [astral-sh/docs](https://github.com/astral-sh/docs) and open a pull request against `main`. The caller controls the release environment and needs `id-token: write` to get the scoped docs token.

```yaml
- name: Publish documentation
  uses: astral-sh/github-actions/publish-docs@<commit-sha>
  with:
    project: uv
    version: ${{ (inputs.plan != '' && fromJson(inputs.plan).announcement_tag) || inputs.ref || 'latest' }}
    sts-api-url: ${{ secrets.RELEASES_STS_API_URL }}
    merge-mode: ${{ inputs.plan != '' && !fromJson(inputs.plan).announcement_tag_is_implicit && 'admin-squash' || 'review' }}
```

Each run creates a new `update-docs-*` branch. The default `merge-mode: review` leaves the PR open. Use `admin-squash` only for approved releases.

For builds identified by a commit, pass the SHA as `version`. Use `title`, `body`, and `branch-suffix` to customize the PR and branch. Set `skip-if-unchanged: true` to skip the PR when there is nothing to commit.
