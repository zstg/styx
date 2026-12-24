
#!/usr/bin/env bash
set -euo pipefail

zig_version="${1:?Usage: ./update-zls.sh ZIG_VERSION}"

api_url="https://releases.zigtools.org/v1/zls/select-version"
encoded_version="$(printf '%s' "$zig_version" | jq -sRr @uri)"

index_json="$(
  curl -fsSL \
    "${api_url}?zig_version=${encoded_version}&compatibility=only-runtime"
)"

declare -A arch=(
  [aarch64]=aarch64
  [arm]=arm
  [loongarch64]=loongarch64
  [powerpc64le]=powerpc64le
  [riscv64]=riscv64
  [x86]=x86
  [x86_64]=x86_64
)

result='{}'

for nix_arch in "${!arch[@]}"; do
  api_arch="${arch[$nix_arch]}-linux"

  url="$(jq -er --arg arch "$api_arch" '.[$arch].tarball' <<< "$index_json")"
  sha256="$(jq -er --arg arch "$api_arch" '.[$arch].shasum' <<< "$index_json")"

  filename="$(basename "$url")"
  signature_file="$(mktemp)"

  trap 'rm -f "$signature_file"' EXIT

  echo "Processing $nix_arch: $filename"

  curl -fsSL "${url}.minisig" -o "$signature_file"

  signature_hash="$(
    nix hash convert \
      --hash-algo sha256 \
      --from hex \
      --to sri \
      "$(sha256sum "$signature_file" | cut -d ' ' -f 1)"
  )"

  artifact_hash="$(
    nix hash convert \
      --hash-algo sha256 \
      --from hex \
      --to sri \
      "$sha256"
  )"

  result="$(
    jq \
      --arg arch "$nix_arch" \
      --arg url "$url" \
      --arg hash "$artifact_hash" \
      --arg signatureHash "$signature_hash" \
      '. + {
        ($arch): {
          url: $url,
          hash: $hash,
          signatureHash: $signatureHash
        }
      }' <<< "$result"
  )"

  rm -f "$signature_file"
  trap - EXIT
done

printf '%s\n' "$result" | jq . > zls-artifacts.json

echo "Updated zls-artifacts.json"
