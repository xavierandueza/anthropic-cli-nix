#!/usr/bin/env bash
# Point sources.json at the newest stable release of anthropics/anthropic-cli.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

repo=anthropics/anthropic-cli

fail() {
  echo "update.sh: $1" >&2
  exit 1
}

auth=()
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  auth=(--header "Authorization: Bearer $GITHUB_TOKEN")
fi

releases="$(curl -fsSL --retry 3 "${auth[@]}" "https://api.github.com/repos/$repo/releases?per_page=100")"

# The repository also publishes sandboxes-v* releases, so match the whole tag.
latest="$(jq -r '
  [ .[]
    | select(.draft or .prerelease | not)
    | .tag_name
    | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))
    | ltrimstr("v")
  ]
  | max_by(split(".") | map(tonumber)) // empty
' <<<"$releases")"
if [[ -z "$latest" ]]; then
  fail "no stable v* release found"
fi

current="$(jq -r .version sources.json)"
if [[ "$latest" == "$current" ]]; then
  echo "Already at $current"
  exit 0
fi

newest="$(printf '%s\n' "$current" "$latest" | sort -V | tail -n 1)"
if [[ "$newest" == "$current" ]]; then
  fail "newest release $latest is older than the pinned $current"
fi

checksums="$(curl -fsSL --retry 3 "https://github.com/$repo/releases/download/v$latest/ant_${latest}_checksums.txt")"

platforms="$(jq -er '.platforms | to_entries[] | "\(.key) \(.value.asset)"' sources.json)"
updated="$(jq --arg version "$latest" '.version = $version' sources.json)"
while read -r system asset; do
  file="ant_${latest}_$asset"
  hex="$(awk -v file="$file" '$2 == file { print $1 }' <<<"$checksums")"
  if [[ ! "$hex" =~ ^[0-9a-f]{64}$ ]]; then
    fail "expected exactly one SHA-256 checksum for $file"
  fi
  hash="$(nix --extra-experimental-features nix-command hash convert --hash-algo sha256 --to sri "$hex")"
  updated="$(jq --arg system "$system" --arg hash "$hash" '.platforms[$system].hash = $hash' <<<"$updated")"
done <<<"$platforms"

printf '%s\n' "$updated" >sources.json
echo "Updated $current -> $latest"
