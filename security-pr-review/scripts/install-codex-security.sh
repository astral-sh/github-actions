#!/usr/bin/env bash
set -euo pipefail

codex_home="${1:?Codex home directory is required}"

mkdir -p "$RUNNER_TEMP/codex-security"
curl --fail --location --silent --show-error \
  --output "$RUNNER_TEMP/codex.tar.gz" \
  https://github.com/openai/codex/releases/download/rust-v0.172.0/codex-x86_64-unknown-linux-musl.tar.gz
printf '%s  %s\n' \
  a2342a8f7f68f088be30620ccfe9cb84162c93a6b56177855961cda3ed6be392 \
  "$RUNNER_TEMP/codex.tar.gz" | sha256sum --check
tar --extract --gzip --file "$RUNNER_TEMP/codex.tar.gz" --directory "$RUNNER_TEMP"
codex="$RUNNER_TEMP/codex-x86_64-unknown-linux-musl"

plugin="$RUNNER_TEMP/codex-security-plugin"
marketplace="$plugin/.agents/plugins/marketplace.json"
jq '.name = "openai-curated-ci" | .plugins |= map(select(.name == "codex-security"))' \
  "$marketplace" > "$RUNNER_TEMP/marketplace.json"
mv "$RUNNER_TEMP/marketplace.json" "$marketplace"

CODEX_HOME="$codex_home" "$codex" plugin marketplace add "$plugin"
CODEX_HOME="$codex_home" "$codex" plugin add \
  codex-security@openai-curated-ci

# codex-action supplies the proxy name and URL. Add the Daybreak capability
# after plugin setup because `codex plugin` rejects an incomplete provider.
cat >> "$codex_home/config.toml" <<'TOML'

[model_providers.codex-action-responses-proxy.capabilities]
cyber_access_programs = true
TOML
