{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  fetchPnpmDeps,
  fetchurl,
  pnpm_12,
  nodejs_26,
  pnpmConfigHook,
  mpv,
  webkitgtk_4_1,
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
    webkitgtk_4_1.dev
    librsvg
    openssl
    libx11 libxcursor libxext libxfixes
    libxi libxrandr libxrender
  ];

  # Pre-fetch the prebuilt V8 static lib so the v8 crate doesn't download at build time
  librusty_v8 = fetchurl {
    url = "https://github.com/denoland/rusty_v8/releases/download/v130.0.7/librusty_v8_release_x86_64-unknown-linux-gnu.a.gz";
    sha256 = "sha256-pkdsuU6bAkcIHEZUJOt5PXdzK424CEgTLXjLtQ80t10=";
  };

  env.RUSTY_V8_ARCHIVE = finalAttrs.librusty_v8;

  mecab-ipadic = fetchurl {
    url = "https://github.com/lindera/mecab-ipadic/archive/refs/tags/2.7.0-20070801.tar.gz";
    sha256 = "sha256-CZ5G6A1V58DWkGeDr/cTdI4a6Q9Gxe+W7BU7vwm/VVA=";
  };

  env.LINDERA_BUILD_DICTIONARY_CACHE_DIR = "$TMPDIR/lindera-cache";
  preConfigure = ''
  mkdir -p "$LINDERA_BUILD_DICTIONARY_CACHE_DIR/0.30.0"
  cp ${finalAttrs.mecab-ipadic} \
    "$LINDERA_BUILD_DICTIONARY_CACHE_DIR/0.30.0/mecab-ipadic-2.7.0-20070801.tar.gz"
  '';
   
  RUSTFLAGS = "-L native=${mpv}/lib";
  doCheck = false;

  preBuild = ''
    cd ui
    pnpm install --frozen-lockfile
    pnpm build
    cd ..
  '';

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
