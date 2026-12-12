{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
  makeDesktopItem,
  copyDesktopItems,
  coreutils,
  wineWow64Packages,
}: let
  wine = wineWow64Packages.staging;
  icon = fetchurl {
    url = "https://home-cdn.reolink.us/wp-content/assets/favicon.png";
    hash = "sha256-pF/qQXT+IF7+sDkciOcNr9A2dQzdH9EeUICjASAGaf0=";
  };
in
  stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "reolink";
    version = "8.21.32";

    src = fetchurl {
      url = "https://home-cdn.reolink.us/files/client/electron-release/reolink_setup_${finalAttrs.version}_0-0.exe";
      hash = "sha256-46pH3SxC+h+XcMPtQGtvlBVhv2dSgcWErXf7n6/Dx0Y=";
    };

    nativeBuildInputs = [_7zz copyDesktopItems];
    unpackPhase = ''
      runHook preUnpack
      7zz x "$src" '$PLUGINSDIR/app-64.7z'
      7zz x '$PLUGINSDIR/app-64.7z' -oapp
      runHook postUnpack
    '';
    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    desktopItems = [
      (makeDesktopItem {
        name = "reolink";
        desktopName = "Reolink";
        comment = "Official Reolink camera and NVR client (Wine)";
        exec = "reolink";
        icon = "reolink";
        categories = ["AudioVideo" "Video" "Security"];
        startupWMClass = "reolink.exe";
      })
    ];

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/reolink" "$out/bin"
      cp -r app/. "$out/lib/reolink/"
      install -Dm644 ${icon} "$out/share/icons/hicolor/32x32/apps/reolink.png"
      cat > "$out/bin/reolink" <<EOF
      #!${stdenvNoCC.shell}
      set -eu
      umask 077
      export WINEPREFIX="\''${XDG_DATA_HOME:-\$HOME/.local/share}/reolink/wine"
      export WINEDLLOVERRIDES="mscoree,mshtml=;\''${WINEDLLOVERRIDES:-}"
      export WINEDEBUG="\''${WINEDEBUG:--all}"
      logDir="\''${XDG_CACHE_HOME:-\$HOME/.cache}/reolink"
      ${coreutils}/bin/mkdir -p "\$WINEPREFIX" "\$logDir"
      # Software rendering also keeps the Add Device window usable under Wine.
      exec ${wine}/bin/wine "$out/lib/reolink/Reolink.exe" --disable-gpu "\$@" \\
        </dev/null >"\$logDir/client.log" 2>&1
      EOF
      chmod +x "$out/bin/reolink"
      runHook postInstall
    '';

    meta = {
      description = "Official Reolink camera and NVR desktop client running under Wine";
      homepage = "https://reolink.com/software-and-manual/";
      license = lib.licenses.unfree;
      platforms = ["x86_64-linux"];
      mainProgram = "reolink";
    };
  })
