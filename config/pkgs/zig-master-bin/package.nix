
{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  zlib,
}:

let
  version = "0.18.0-dev.2015+515fccac4"; # see https://ziglang.org/download/index.json

  zigArch = {
    x86_64-linux = "x86_64";
    aarch64-linux = "aarch64";
  }.${stdenv.hostPlatform.system}
    or (throw "Unsupported platform: ${stdenv.hostPlatform.system}");

  hashes = {
    x86_64-linux = "sha256-LkVzosXzRPTDKjumFIjboSaq9sLhsXi57Y57ATcLpeo=";
    aarch64-linux = "sha256-Gzytm7MeuPv7ai8yxrA2kDEkhT1gNtZh70XW1bBwwns=";
  };

  src = fetchurl {
    url = "https://ziglang.org/builds/zig-${zigArch}-linux-${version}.tar.xz";
    hash = hashes.${stdenv.hostPlatform.system}
      or (throw "Unsupported platform: ${stdenv.hostPlatform.system}");
  };
in
stdenvNoCC.mkDerivation {
  pname = "zig-master";
  inherit version src;

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    zlib
  ];

  dontBuild = true;
  dontStrip = true;

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall

    cd zig-${zigArch}-linux-${version}

    install -Dm755 zig $out/bin/zig

    mkdir -p $out/lib/zig
    cp -a lib/. $out/lib/zig/

    mkdir -p $out/share/doc/zig
    cp -a doc/. $out/share/doc/zig/

    install -Dm644 LICENSE \
      $out/share/licenses/zig-master/LICENSE

    runHook postInstall
  '';

  meta = {
    description = "Zig programming language and toolchain (master development build)";
    homepage = "https://ziglang.org/";
    license = lib.licenses.mit;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "zig";
  };
}
