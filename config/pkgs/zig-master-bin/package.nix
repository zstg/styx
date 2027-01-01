
{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  zlib,
}:

let
  version = "0.18.0-dev.2087+e861c5192"; # see https://ziglang.org/download/index.json

  zigArch = {
    x86_64-linux = "x86_64";
    aarch64-linux = "aarch64";
  }.${stdenv.hostPlatform.system}
    or (throw "Unsupported platform: ${stdenv.hostPlatform.system}");

  hashes = {
    x86_64-linux = "sha256-kvfzk35LWG/EkN2AauMC3iqzwFlVqBuf+8O/J1iW7vA=";
    aarch64-linux = "sha256-4/osi13M1mVMGyKJQb+nbEGUn0DwIGWHGNgqlhoFZXc=";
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
