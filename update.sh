#!/usr/bin/env bash
# Bump sources.json to the latest (or given) pear release.
# Usage: ./update.sh [version]   e.g. ./update.sh 3.7.0
# Exits 0 without changes if sources.json is already at that version.
# Uses $GITHUB_TOKEN (if set) to avoid GitHub API rate limits.
set -euo pipefail
cd "$(dirname "$0")"

auth=()
if [ -n "${GITHUB_TOKEN:-}" ]; then
  auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi

version="${1:-$(curl -fsSL "${auth[@]}" https://api.github.com/repos/holepunchto/pear/releases/latest | jq -r .tag_name)}"
version="${version#v}"
current=$(jq -r .version sources.json)

if [ "$version" = "$current" ]; then
  echo "pear is already at $current"
  exit 0
fi
echo "pear version: $current -> $version"

json=$(jq -n --arg v "$version" '{version: $v}')
for pair in x86_64-linux:linux-x64 aarch64-linux:linux-arm64 x86_64-darwin:darwin-x64 aarch64-darwin:darwin-arm64; do
  system="${pair%%:*}"
  asset="pear-${pair#*:}.zip"
  url="https://github.com/holepunchto/pear/releases/download/v${version}/${asset}"
  hash=$(nix store prefetch-file --json "$url" | jq -r .hash)
  echo "  $system $hash"
  json=$(jq --arg s "$system" --arg a "$asset" --arg h "$hash" '.[$s] = {asset: $a, hash: $h}' <<<"$json")
done

echo "$json" > sources.json
echo "sources.json updated"
