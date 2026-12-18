# Publish versions

Update `v1/<project>.ndjson` in [astral-sh/versions](https://github.com/astral-sh/versions) and open a pull request against `main`. Install uv first. The caller controls the release environment and needs `id-token: write` to get the scoped versions token.

```yaml
- name: Publish versions
  uses: astral-sh/github-actions/publish-versions@<commit-sha>
  with:
    project: uv
    release: ${{ fromJson(inputs.plan).announcement_tag }}
    plan: ${{ inputs.plan }}
    sts-api-url: ${{ secrets.RELEASES_STS_API_URL }}
    merge-mode: ${{ !fromJson(inputs.plan).announcement_tag_is_implicit && 'admin-squash' || 'review' }}
```

Pass a cargo-dist `plan` or supply a prepared NDJSON `metadata-file` instead. The conversion and insertion scripts run from a pinned checkout, separate from the current registry data.

Each run creates a new `update-versions-*` branch. Use `title` and `commit-message` to override the project and release defaults. The default `merge-mode: review` leaves the PR open. Use `admin-squash` only for approved releases.
