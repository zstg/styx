{ lib
, stdenvNoCC
, fetchurl
, runCommand
, writeShellScriptBin
, electron
, imagemagick
, libayatana-appindicator
, libappindicator-gtk3
, libdbusmenu-gtk3
, gtk3
, makeWrapper
}:

let
  pname = "sable-electron";
  version = "unstable";

  rawTrayIcon = fetchurl {
    url = "https://raw.githubusercontent.com/SableClient/sable-next/refs/heads/main/src-tauri/icons/64x64.png";
    sha256 = "1xrawcg17ggajw9cq3wama7qf5xpd1qn11j44w0aabgzha88w0y2";
  };

  rawMainIcon = fetchurl {
    url = "https://raw.githubusercontent.com/SableClient/sable-next/refs/heads/main/src-tauri/icons/icon.png";
    sha256 = "1lq4j8v6h42ai20gjn810dhjvrj67y2shaif800xvzl59js5jmkd";
  };

  stripWhiteBg = name: src:
    runCommand "${name}.png" {
      nativeBuildInputs = [ imagemagick ];
    } ''
      w=$(magick identify -format "%w" "${src}")
      h=$(magick identify -format "%h" "${src}")
      wm1=$((w - 1))
      hm1=$((h - 1))

      magick "${src}" -alpha set -fuzz 10% -fill none \
        -draw "color 0,0 floodfill" \
        -draw "color $wm1,0 floodfill" \
        -draw "color 0,$hm1 floodfill" \
        -draw "color $wm1,$hm1 floodfill" \
        "PNG32:$out"
    '';

  sableTrayIcon = stripWhiteBg "sable-tray-icon" rawTrayIcon;
  sableMainIcon = stripWhiteBg "sable-main-icon" rawMainIcon;

  appDir = runCommand "${pname}-app" {} ''
    mkdir -p $out

    cat > $out/package.json <<'EOF'
    {
      "name": "sable",
      "main": "main.js"
    }
    EOF

    cat > $out/main.js <<'EOF'
    const { app, BrowserWindow, Tray, Menu, nativeImage, session, shell } = require('electron');

    let mainWindow = null;
    let tray = null;
    let isQuitting = false;

    const isAuthOrAppUrl = (url) =>
      !url ||
      url === 'about:blank' ||
      url.startsWith('https://app.sable.moe') ||
      url.startsWith('https://matrix.org') ||
      url.includes('/_matrix/') ||
      url.includes('/oauth2/') ||
      url.includes('/oidc/');

    const extractDeepLink = (argv) =>
      argv.find((arg) => arg.startsWith('moe.sable.app://') || arg.startsWith('sable://'));

    const handleDeepLink = (url) => {
      if (!url || !mainWindow) return;
      mainWindow.show();
      mainWindow.focus();
      mainWindow.loadURL(url.replace(/^(moe\.sable\.app|sable):\/\//, 'https://app.sable.moe/'));
    };

    const gotLock = app.requestSingleInstanceLock();

    if (!gotLock) {
      app.quit();
    } else {
      app.on('second-instance', (event, commandLine) => {
        if (mainWindow) {
          mainWindow.show();
          mainWindow.focus();
          const url = extractDeepLink(commandLine);
          if (url) handleDeepLink(url);
        }
      });

      app.whenReady().then(() => {
        session.defaultSession.setPermissionRequestHandler((webContents, permission, callback) => {
          const allowed = [
            'notifications',
            'media',
            'mediaKeySystem',
            'fullscreen',
            'clipboard-sanitized-write'
          ];
          callback(allowed.includes(permission));
        });

        const windowIcon = nativeImage.createFromPath('${sableMainIcon}');
        const trayIcon = nativeImage.createFromPath('${sableTrayIcon}')
          .resize({ width: 22, height: 22 });

        mainWindow = new BrowserWindow({
          width: 1200,
          height: 800,
          title: 'Sable',
          icon: windowIcon,
          autoHideMenuBar: true,
          webPreferences: {
            contextIsolation: true,
            sandbox: true,
          },
        });

        const initialUrl = extractDeepLink(process.argv);

        if (initialUrl) {
          handleDeepLink(initialUrl);
        } else {
          mainWindow.loadURL('https://app.sable.moe');
        }

        mainWindow.webContents.setWindowOpenHandler(({ url }) => {
          if (isAuthOrAppUrl(url)) {
            return {
              action: 'allow',
              overrideBrowserWindowOptions: {
                width: 520,
                height: 700,
                autoHideMenuBar: true,
                icon: windowIcon,
                webPreferences: {
                  contextIsolation: true,
                  sandbox: true,
                },
              },
            };
          }

          shell.openExternal(url);
          return { action: 'deny' };
        });

        mainWindow.on('close', (event) => {
          if (!isQuitting) {
            event.preventDefault();
            mainWindow.hide();
          }
        });

        tray = new Tray(trayIcon);
        tray.setToolTip('Sable Matrix');

        tray.setContextMenu(Menu.buildFromTemplate([
          {
            label: 'Show/Hide',
            click: () => (
              mainWindow.isVisible()
                ? mainWindow.hide()
                : mainWindow.show()
            ),
          },
          { type: 'separator' },
          {
            label: 'Quit Sable',
            click: () => {
              isQuitting = true;
              app.quit();
            },
          },
        ]));

        tray.on('click', () => (
          mainWindow.isVisible()
            ? mainWindow.hide()
            : mainWindow.show()
        ));
      });
    }
    EOF
  '';

in
stdenvNoCC.mkDerivation {
  inherit pname version;

  dontUnpack = true;
  dontBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    mkdir -p $out/share/applications
    mkdir -p $out/share/icons/hicolor/256x256/apps

    cp ${sableMainIcon} $out/share/icons/hicolor/256x256/apps/sable.png

    makeWrapper ${electron}/bin/electron $out/bin/sable \
      --add-flags "--ozone-platform-hint=auto" \
      --add-flags "--enable-wayland-ime" \
      --add-flags "${appDir}" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [
        libayatana-appindicator
        libappindicator-gtk3
        libdbusmenu-gtk3
        gtk3
      ]}" \
      --set-default XDG_CURRENT_DESKTOP KDE

    cat > $out/share/applications/sable.desktop <<EOF
    [Desktop Entry]
    Name=Sable
    GenericName=Matrix Client
    Exec=$out/bin/sable %u
    Icon=sable
    Type=Application
    Categories=Network;InstantMessaging;
    MimeType=x-scheme-handler/moe.sable.app;x-scheme-handler/sable;
    StartupWMClass=sable
    EOF

    runHook postInstall
  '';

  meta = {
    description = "Sable Matrix client packaged with Electron";
    homepage = "https://app.sable.moe";
    license = lib.licenses.agpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "sable";
  };
}
