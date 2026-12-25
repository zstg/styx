#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

index_file="$(mktemp)"
trap 'rm -f "$index_file"' EXIT

curl -fsSL https://ziglang.org/download/index.json -o "$index_file"

version="$(jq -er '.master.version' "$index_file")"

hex_to_sri() {
  if nix hash convert --hash-algo sha256 --from hex --to sri "$1" 2>/dev/null; then
    return
  fi
  nix hash to-sri --type sha256 "$1"
}

hash_for() {
  local arch="$1"
  local sha256
  sha256="$(jq -er --arg arch "$arch" '.master[$arch].shasum' "$index_file")"
  hex_to_sri "$sha256"
}

x86_64_hash="$(hash_for x86_64-linux)"
aarch64_hash="$(hash_for aarch64-linux)"

sed -i -E \
  "s|^  version = \"[^\"]*\";|  version = \"${version}\";|" \
  package.nix

sed -i -E \
  "s|^(    x86_64-linux = )\"sha256-[^\"]*\";|\1\"${x86_64_hash}\";|" \
  package.nix

sed -i -E \
  "s|^(    aarch64-linux = )\"sha256-[^\"]*\";|\1\"${aarch64_hash}\";|" \
  package.nix

echo ">>> zig-master-bin updated to ${version}"
