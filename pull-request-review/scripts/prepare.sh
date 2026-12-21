#!/usr/bin/env bash
set -euo pipefail

script_directory="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
args=(--commit-id "$HEAD_SHA")
if [[ -n "${REVIEW_ARTIFACT_NAME:-}" ]]; then
  args+=(--artifact "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY" "${MERGE_BASE:?Review merge base is required}")
fi

delimiter="review-$(openssl rand -hex 16)"
{
  printf 'result<<%s\n' "$delimiter"
  printf '%s\n' "$REVIEW_RESULT" \
    | uv run --locked --script "$script_directory/agent-review-to-github-comments.py" "${args[@]}"
  printf '%s\n' "$delimiter"
} >> "$GITHUB_OUTPUT"
