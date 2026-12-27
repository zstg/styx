{
  lib,
  appimageTools,
  fetchurl,
  makeDesktopItem,
}:

let
  pname = "limusic";
  version = "2.0.1";

  src = fetchurl {
    url = "https://github.com/SimoHypers/limusic/releases/download/v${version}/limusic_${version}_amd64.AppImage";
    hash = "sha256-V1Ug4wYylqNW6H5gGjEyaXm1DlfkCgtWycPJOemtKf8=";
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
