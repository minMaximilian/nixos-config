{
  lib,
  stdenv,
  stdenvNoCC,
  codex,
  fetchurl,
  autoPatchelfHook,
  glibc,
  ncurses,
}: let
  codexVersion = "0.174.0";
  codexPackage =
    # Remove once nixos-unstable includes https://github.com/openai/codex/releases/tag/rust-v0.174.0
    if stdenv.hostPlatform.system == "x86_64-linux" && lib.versionOlder codex.version codexVersion
    then
      stdenvNoCC.mkDerivation {
        pname = "codex";
        version = codexVersion;
        src = fetchurl {
          url = "https://releases.openai.com/codex/releases/${codexVersion}/codex-package-x86_64-unknown-linux-musl.tar.gz";
          hash = "sha256-w1TQhxRSFUnxt/aN4AwezqsWcu9iH0IegDugVqelEBM=";
        };
        dontUnpack = true;
        nativeBuildInputs = [autoPatchelfHook];
        buildInputs = [
          glibc
          ncurses
        ];
        installPhase = ''
          runHook preInstall
          mkdir -p "$out"
          tar -xzf "$src" -C "$out"
          runHook postInstall
        '';
        doInstallCheck = true;
        installCheckPhase = ''
          test "$("$out/bin/codex" --version)" = "codex-cli ${codexVersion}"
        '';
        meta =
          codex.meta
          // {
            sourceProvenance = [lib.sourceTypes.binaryNativeCode];
            platforms = ["x86_64-linux"];
          };
      }
    else codex;
in
  codexPackage
