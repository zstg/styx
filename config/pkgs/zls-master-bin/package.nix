
{
  lib,
  stdenvNoCC,
  fetchurl,
  minisign,
  makeWrapper,
  zig-master-bin,
}:

let
  pname = "zls-master-bin";
  version = "0.18.0-dev.1936+475c4cee8";

  zlsArch = {
    x86_64-linux = "x86_64";
    aarch64-linux = "aarch64";
    armv7l-linux = "arm";
    riscv64-linux = "riscv64";
    powerpc64le-linux = "powerpc64le";
    loongarch64-linux = "loongarch64";
  }.${stdenvNoCC.hostPlatform.system}
    or (throw "Unsupported platform: ${stdenvNoCC.hostPlatform.system}");

  zigVersion = zig-master-bin.version;
  apiUrl =
    "https://releases.zigtools.org/v1/zls/select-version"
    + "?zig_version=${builtins.replaceStrings [ "+" ] [ "%2B" ] zigVersion}"
    + "&compatibility=only-runtime";

  apiResponse = builtins.fromJSON (
    builtins.readFile (
      builtins.fetchurl {
        url = apiUrl;
        name = "zls-version-index.json";
        sha256 = "sha256-sQ5i08DskYuvIHe5YzZjzsx8OLGV2wmIYwBZrY+6MJ8=";
      }
    )
  );

  artifact = apiResponse."${zlsArch}-linux";

  src = fetchurl {
    url = artifact.tarball;
    sha256 = "sha256-XCZBW6RB5el9SMabVJoJbNYhyQjDKRRZ29wlT1g1sn8=";
  };

  signature = fetchurl {
    url = "${artifact.tarball}.minisig";
    sha256 = "sha256-rdh5hAIPqo/zqKPaa6iQ6LL3FoXlqZiOqm3r/9o0kV0=";
  };

in
stdenvNoCC.mkDerivation {
  inherit pname version src;

  nativeBuildInputs = [
    minisign
    makeWrapper
  ];

  dontBuild = true;
  dontStrip = true;

  unpackPhase = ''
    runHook preUnpack
    tar -xf "$src"
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    minisign -V \
      -P "RWR+9B91GBZ0zOjh6Lr17+zKf5BoSuFvrx2xSeDE57uIYvnKBGmMjOex" \
      -m "$src" \
      -x "${signature}"

    mkdir -p "$out/lib/zls-master"
    mkdir -p "$out/share/doc/zls-master"
    mkdir -p "$out/share/licenses/zls-master"
    mkdir -p "$out/bin"

    install -Dm755 zls "$out/lib/zls-master/zls"

    if [ -d lib ]; then
      cp -a lib/. "$out/lib/zls-master/"
    fi

    if [ -f README.md ]; then
      install -Dm644 README.md "$out/share/doc/zls-master/README.md"
    fi

    install -Dm644 LICENSE "$out/share/licenses/zls-master/LICENSE"

    makeWrapper "$out/lib/zls-master/zls" \
      "$out/bin/zls-master" \
      --prefix PATH : "${zig-master-bin}/bin"

    makeWrapper "$out/lib/zls-master/zls" \
      "$out/bin/zls" \
      --prefix PATH : "${zig-master-bin}/bin"

    runHook postInstall
  '';

  meta = {
    description = "A language server for Zig (master development build)";
    homepage = "https://zigtools.org/zls";
    license = lib.licenses.mit;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "armv7l-linux"
      "riscv64-linux"
      "powerpc64le-linux"
      "loongarch64-linux"
    ];
    mainProgram = "zls";
  };
}
