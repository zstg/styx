{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpm_12,
  nodejs_26,
  pnpmConfigHook,
  mpv,
  webkitgtk_6_0,
  librsvg,
  openssl,
  pkg-config,
  wrapGAppsHook3,
  libx11,
  libxcursor,
  libxext,
  libxfixes,
  libxi,
  libxrandr,
  libxrender,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "limusic";
  version = "1.5.0";

  src = fetchFromGitHub {
    owner = "SimoHypers";
    repo = "limusic";
    tag = "v${finalAttrs.version}";
    hash = "sha256-JXLVDMdPg0joisjhmv9CRclWCvV7K0AMq1Soc/PQxZQ=";
  };

  cargoLock = {
    lockFile = ./Cargo.lock;
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_12;
    fetcherVersion = 4;
    sourceRoot = "${finalAttrs.src.name}/ui";
    hash = "sha256-kCeM8uO1hFJZg+X60seU9AiIAxZvkPJ9Lb4FoypLQsQ=";   
  };
  pnpmRoot = "ui";
  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook3
    pnpm_12
    pnpmConfigHook
    nodejs_26
  ];

  buildInputs = [
    mpv
    webkitgtk_6_0.dev
    librsvg
    openssl
    libx11 libxcursor libxext libxfixes
    libxi libxrandr libxrender
  ];

  preBuild = ''
    cd ui
    pnpm install --frozen-lockfile
    pnpm build
    cd ..
  '';

  RUSTFLAGS = "-L native=${mpv}/lib";
  doCheck = false;

  installPhase = ''
    install -Dm755 target/release/limusic $out/bin/limusic
    install -Dm644 src-tauri/icons/512x512.png \
      $out/share/icons/hicolor/512x512/apps/limusic.png

    mkdir -p $out/share/applications
    cat > $out/share/applications/limusic.desktop <<EOF
[Desktop Entry]
Type=Application
Name=Limusic
Comment=Native desktop YouTube Music client
Exec=limusic
Icon=limusic
Categories=Audio;Player;
EOF
  '';

  meta = with lib; {
    description = "Native desktop YouTube Music client (Tauri, ad-free playback via libmpv)";
    homepage = "https://github.com/SimoHypers/limusic";
    license = licenses.gpl3Only;
    platforms = platforms.linux;
    mainProgram = "limusic";
  };
})
