{
  lib,
  appimageTools,
  fetchurl,
  makeDesktopItem,
}:

let
  pname = "limusic";
  version = "2.0.0";

  src = fetchurl {
    url = "https://github.com/SimoHypers/limusic/releases/download/v${version}/limusic_${version}_amd64.AppImage";
    hash = "sha256-EAEjlwTgug/uL3dpIzA6crzK00YPVsg8BJpkC1fdCDs=";
  };

  desktopItem = makeDesktopItem {
    name = "limusic";
    desktopName = "Limusic";
    comment = "Native desktop YouTube Music client";
    exec = "limusic %u";
    icon = "limusic-app";
    type = "Application";
    categories = [ "AudioVideo" "Audio" "Music" ];
    mimeTypes = [ "x-scheme-handler/limusic" ];
    startupWMClass = "limusic-app";
  };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm644 ${desktopItem}/share/applications/limusic.desktop \
      $out/share/applications/limusic.desktop
  '';

  meta = {
    description = "Native desktop YouTube Music client";
    homepage = "https://github.com/SimoHypers/limusic";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "limusic";
  };
}
