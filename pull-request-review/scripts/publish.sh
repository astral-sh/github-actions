#!/usr/bin/env bash
set -euo pipefail

: "${HEAD_SHA:?Pull request head SHA is required}"
: "${PULL_REQUEST_NUMBER:?Pull request number is required}"
: "${GITHUB_REPOSITORY:?Repository is required}"
: "${REVIEW_RESULT:?Prepared review findings are required}"

printf '%s\n' "$REVIEW_RESULT" > "$RUNNER_TEMP/review.json"

if [[ -n "${REVIEW_ARTIFACT_NAME:-}" ]]; then
  # An artifact with no findings still replaces the report for the previous commit.
  jq --exit-status --arg head "$HEAD_SHA" \
    '.commit_oid == $head and (.body | type == "string")' "$RUNNER_TEMP/review.json" > /dev/null
elif jq --exit-status '.comments == []' "$RUNNER_TEMP/review.json" > /dev/null; then
  echo "No actionable findings to publish."
  exit 0
fi

current_head_sha="$(
  gh pr view "$PULL_REQUEST_NUMBER" \
    --repo "$GITHUB_REPOSITORY" \
    --json headRefOid \
    --jq '.headRefOid'
)"
if [ "$current_head_sha" != "$HEAD_SHA" ]; then
  echo "The pull request head changed; skipping stale review findings."
  exit 0
fi

if [[ -n "${REVIEW_ARTIFACT_NAME:-}" ]]; then
  name="$(jq -ner --arg name "$REVIEW_ARTIFACT_NAME" '$name | select(. != "." and . != "..") | @uri')"
  gh api --method PUT \
    -H "X-GitHub-Api-Version: 2026-03-10" \
    "repos/$GITHUB_REPOSITORY/pulls/$PULL_REQUEST_NUMBER/artifacts/$name" \
    --input - --silent < "$RUNNER_TEMP/review.json"
  exit 0
fi

jq --compact-output '.comments[]' "$RUNNER_TEMP/review.json" |
while IFS= read -r comment; do
  printf '%s\n' "$comment" |
    gh api \
      --method POST \
      "repos/$GITHUB_REPOSITORY/pulls/$PULL_REQUEST_NUMBER/comments" \
      --input - \
      --silent
done
