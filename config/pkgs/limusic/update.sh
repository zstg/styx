#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

current_version="$(
  sed -nE 's/^[[:space:]]*version = "([^"]+)".*/\1/p' package.nix | head -n 1
)"

curl_args=(-fsSL -H "Accept: application/vnd.github+json")
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  curl_args+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
fi

release="$(curl "${curl_args[@]}" \
  https://api.github.com/repos/SimoHypers/limusic/releases/latest)"

tag="$(jq -er '.tag_name' <<< "$release")"
version="${tag#v}"

if [[ "$version" == "$current_version" ]]; then
  echo ">>> limusic is already up to date (${version})"
  exit 0
fi

asset_url="$(jq -er \
  --arg name "limusic_${version}_amd64.AppImage" \
  '.assets[] | select(.name == $name) | .browser_download_url' \
  <<< "$release")"

src_hash="$(
  nix store prefetch-file --json "$asset_url" | jq -er '.hash'
)"

sed -i -E \
  "s|^  version = \"[^\"]*\";|  version = \"${version}\";|" \
  package.nix

sed -i -E \
  "s|^(    hash = )\"sha256-[^\"]*\";|\1\"${src_hash}\";|" \
  package.nix

echo ">>> limusic updated from ${current_version} to ${version}"
