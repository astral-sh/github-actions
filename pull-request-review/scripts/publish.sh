#!/usr/bin/env bash
set -euo pipefail

: "${HEAD_SHA:?Pull request head SHA is required}"
: "${PULL_REQUEST_NUMBER:?Pull request number is required}"
: "${GITHUB_REPOSITORY:?Repository is required}"
: "${REVIEW_RESULT:?Prepared review findings are required}"

if [[ -n "${REVIEW_ARTIFACT_NAME:-}" ]]; then
  # A clean artifact still replaces the previous report.
  jq --exit-status --arg head "$HEAD_SHA" \
    '.commit_oid == $head and (.body | type == "string")' <<< "$REVIEW_RESULT" > /dev/null
elif jq --exit-status '.comments == []' <<< "$REVIEW_RESULT" > /dev/null; then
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

pull="repos/$GITHUB_REPOSITORY/pulls/$PULL_REQUEST_NUMBER"
if [[ -n "${REVIEW_ARTIFACT_NAME:-}" ]]; then
  name="$(jq -ner --arg name "$REVIEW_ARTIFACT_NAME" '$name | select(. != "." and . != "..") | @uri')"
  gh api --method PUT \
    -H "X-GitHub-Api-Version: 2026-03-10" \
    "$pull/artifacts/$name" --input - --silent <<< "$REVIEW_RESULT"
  exit 0
fi

jq --compact-output '.comments[]' <<< "$REVIEW_RESULT" |
while IFS= read -r comment; do
  gh api --method POST "$pull/comments" --input - --silent <<< "$comment"
done
