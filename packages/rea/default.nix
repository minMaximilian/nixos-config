{
  lib,
  buildNpmPackage,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  nodejs_24,
  stdenv,
}: let
  nodejs = nodejs_24;
  version = (lib.importJSON ./package.json).dependencies.rea-agents;
  # The optional npm install hook downloads this binding; fetch it reproducibly.
  fridaBinding = fetchurl {
    url = "https://github.com/frida/frida/releases/download/17.23.2/frida-v17.23.2-napi-v8-linux-x64.tar.gz";
    hash = "sha256-n6j2aM6R6wNxPoVk3k+PveIyIz7pHXKcFnc/3hHbrpU=";
  };
in
  buildNpmPackage {
    pname = "rea";
    inherit version;
    src = ./.;
    inherit nodejs;
    npmFlags = ["--ignore-scripts"];
    npmDepsHash = "sha256-tlxavOeh3YtbMPS2wfxG4PQISptQSz5mm+58Cx3vzBs=";
    dontNpmBuild = true;
    nativeBuildInputs = [makeWrapper autoPatchelfHook];
    buildInputs = [stdenv.cc.cc.lib];
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/rea" "$out/bin"
      cp -r node_modules "$out/lib/rea/"
      tar -xzf ${fridaBinding} -C "$out/lib/rea/node_modules/rea-agents/node_modules/frida"
      makeWrapper "${nodejs}/bin/node" "$out/bin/rea" \
        --add-flags "$out/lib/rea/node_modules/rea-agents/scripts/rea.mjs" \
        --prefix PATH : "${lib.makeBinPath [nodejs]}"
      ln -s rea "$out/bin/rea-agents"
      runHook postInstall
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      test "$("$out/bin/rea" --version)" = "${version}"
      runHook postInstallCheck
    '';
    meta = {
      description = "Reverse engineer applications with a CLI and MCP server";
      homepage = "https://github.com/morluto/rea";
      license = lib.licenses.mit;
      mainProgram = "rea";
      platforms = ["x86_64-linux"];
    };
  }
