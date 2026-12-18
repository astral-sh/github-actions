#!/usr/bin/env bash
set -euo pipefail

# The caller workflow can be edited in the PR. It may select a fixed
# installation mode, but its inputs must never be evaluated as shell code.
export UV_PROJECT_ENVIRONMENT="$RUNNER_TEMP/pull-request-review-tools"
case "${REVIEW_SETUP:-}" in
  uv-sync-dev)
    if [[ -f crates/uv-python-managed/download-metadata.json ]]; then
      export UV_PYTHON_DOWNLOADS_JSON_URL="$GITHUB_WORKSPACE/crates/uv-python-managed/download-metadata.json"
    fi
    uv sync --locked --only-dev
    ;;
  uv-sync-workspace)
    uv sync --frozen --all-packages
    ;;
  "") ;;
  *)
    echo "Unknown review setup mode." >&2
    exit 1
    ;;
esac
if [[ -n "${REVIEW_SETUP:-}" ]]; then
  echo "$UV_PROJECT_ENVIRONMENT/bin" >> "$GITHUB_PATH"
fi

models="$(cd -- "${THREAT_MODELS:?Threat model directory is required}" && pwd -P)"
if [[ "$models" != "$(pwd -P)"/* ]]; then
  echo "Threat models must be inside the caller checkout." >&2
  exit 1
fi

# Save configuration and helpers before switching to the PR head.
review_source="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
review_config="$RUNNER_TEMP/pull-request-review"
printf 'REVIEW_CONFIG=%s\n' "$review_config" >> "$GITHUB_ENV"
mkdir -p "$review_config/codex" "$review_config/references"
cp "$review_source/config.toml" "$review_config/codex/config.toml"
cp "$review_source/prompt.md" "$review_source/schema.json" "$review_config/"
cp -R "$review_source/scripts" "$review_config/"
cp -R "$models/." "$review_config/references/"
git rev-parse HEAD > "$review_config/configuration-revision.txt"
printf 'config-directory=%s\n' "$review_config" >> "$GITHUB_OUTPUT"
