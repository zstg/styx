#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

zig_version="$(
  sed -nE 's/^[[:space:]]*version = "([^"]+)".*/\1/p' \
    ../zig-master-bin/package.nix | head -n 1
)"
if [[ -z "$zig_version" ]]; then
  echo "!!! Could not determine zig-master-bin version" >&2
  exit 1
fi

api_url="https://releases.zigtools.org/v1/zls/select-version"
encoded_version="$(printf '%s' "$zig_version" | jq -sRr @uri)"
index_url="${api_url}?zig_version=${encoded_version}&compatibility=only-runtime"

index_file="$(mktemp)"
signature_file="$(mktemp)"
trap 'rm -f "$index_file" "$signature_file"' EXIT

curl -fsSL "$index_url" -o "$index_file"

version="$(jq -er '.version' "$index_file")"
artifact_url="$(jq -er '.["x86_64-linux"].tarball' "$index_file")"
artifact_shasum="$(jq -er '.["x86_64-linux"].shasum' "$index_file")"

curl -fsSL "${artifact_url}.minisig" -o "$signature_file"

hex_to_sri() {
  if nix hash convert --hash-algo sha256 --from hex --to sri "$1" 2>/dev/null; then
    return
  fi
  nix hash to-sri --type sha256 "$1"
}

file_to_sri() {
  hex_to_sri "$(sha256sum "$1" | cut -d' ' -f1)"
}

api_hash="$(file_to_sri "$index_file")"
src_hash="$(hex_to_sri "$artifact_shasum")"
signature_hash="$(file_to_sri "$signature_file")"

sed -i -E \
  "s|^  version = \"[^\"]*\";|  version = \"${version}\";|" \
  package.nix

sed -i -E \
  "/name = \"zls-version-index.json\";/{n;s|sha256 = \"[^\"]*\";|sha256 = \"${api_hash}\";|}" \
  package.nix

sed -i -E \
  "/url = artifact.tarball;/{n;s|sha256 = \"[^\"]*\";|sha256 = \"${src_hash}\";|}" \
  package.nix

sed -i -E \
  "/\.minisig\";/{n;s|sha256 = \"[^\"]*\";|sha256 = \"${signature_hash}\";|}" \
  package.nix

echo ">>> zls-master-bin updated to ${version} (for zig ${zig_version})"
