{
  lib,
  stdenv,
  fetchurl,
  appimageTools,
}:

let
  pname = "zapfast";
  version = "0.23.0";

  archMap = {
    x86_64-linux = "x86_64";
    aarch64-linux = "aarch64";
  };

  arch =
    archMap.${stdenv.hostPlatform.system}
      or (throw "Unsupported system for ${pname} AppImage: ${stdenv.hostPlatform.system}");

  hashes = {
    x86_64-linux = "sha256-NWocZV7QHhNVh969nQLhPewnF3azN90YTZTL+6wFU58=";
    aarch64-linux = "sha256-yZbIeQeLWNyt0z8ymDS4wPcFzJhhT2fPu14tWlSgCTY=";
  };

  src = fetchurl {
    url = "https://github.com/crmne/zapfast/releases/download/v${version}/zapfast-${version}-${arch}.AppImage";
    hash = hashes.${stdenv.hostPlatform.system};
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = pkgs: with pkgs; [
    libxkbcommon
    wayland
    libGL
    libx11
    libxcursor
    libxi
    libxrandr
    alsa-lib
    pipewire
    sqlcipher
    openssl
  ];

  extraInstallCommands =
    let
      appimageContents = appimageTools.extractType2 {
        inherit pname version src;
      };
    in
    ''
      install -Dm444 ${appimageContents}/zapfast.desktop -t $out/share/applications
      install -Dm444 ${appimageContents}/zapfast.svg -t $out/share/icons/hicolor/scalable/apps
      substituteInPlace $out/share/applications/zapfast.desktop \
        --replace-fail 'Exec=zapfast' "Exec=$out/bin/${pname}"
    '';

  meta = {
    description = "Fast native WhatsApp client";
    homepage = "https://zapfast.rocks";
    changelog = "https://github.com/crmne/zapfast/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "zapfast";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
