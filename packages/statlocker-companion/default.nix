{
  lib,
  appimageTools,
  fetchurl,
  coreutils,
}: let
  pname = "statlocker-companion";
  version = "1.2.7";
  src = fetchurl {
    url = "https://updates.statlocker.gg/companion/${version}/${pname}_${version}_amd64.AppImage";
    hash = "sha256-VVEoHRXCllXCHUI+TK/H0AYL6kVYYHsc2OuxDdo4Qlo=";
  };
  contents = appimageTools.extract {inherit pname version src;};
  recorder = "${contents}/usr/lib/statlocker-companion/resources/gsr";
in
  appimageTools.wrapType2 {
    inherit pname version src;

    extraPkgs = pkgs: [pkgs.libgpg-error];
    # Upstream copies the recorder with store permissions, then cannot write its
    # fingerprint or replace it. Seed a writable runtime before its startup tasks.
    profile = ''
      umask 077
      recorderDir="''${XDG_DATA_HOME:-$HOME/.local/share}/statlocker-companion/gsr"
      if [ "$(${coreutils}/bin/cat "$recorderDir/.nix-source" 2>/dev/null)" != "${recorder}" ]; then
        ${coreutils}/bin/mkdir -p "$(${coreutils}/bin/dirname "$recorderDir")"
        if [ -d "$recorderDir" ]; then
          ${coreutils}/bin/chmod -R u+w "$recorderDir"
          ${coreutils}/bin/rm -rf "$recorderDir"
        fi
        ${coreutils}/bin/cp -r ${recorder} "$recorderDir"
        ${coreutils}/bin/chmod -R u+w "$recorderDir"
        ${coreutils}/bin/stat -c '%s:%Y' ${recorder}/bin/gpu-screen-recorder > "$recorderDir/.statlocker-src"
        printf '%s\n' '${recorder}' > "$recorderDir/.nix-source"
      fi
    '';
    extraInstallCommands = ''
      mkdir -p "$out/share"
      cp -r ${contents}/usr/share/{applications,icons} "$out/share/"
      substituteInPlace "$out/share/applications/${pname}.desktop" \
        --replace-fail 'Name=statlocker-companion' 'Name=Statlocker Companion' \
        --replace-fail 'Categories=' 'Categories=Game;'
    '';

    meta = {
      description = "Official Deadlock companion with match uploads, statistics and highlight clipping";
      homepage = "https://statlocker.gg/deadlock-companion-app";
      license = lib.licenses.unfree;
      platforms = ["x86_64-linux"];
      mainProgram = pname;
    };
  }
