{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  bun,
  chromium,
  ompSource,
}: let
  version = "18.4.9";
  runtimeLibraries = [stdenv.cc.cc.lib];
in
  stdenvNoCC.mkDerivation {
    pname = "omp-bin";
    inherit version;

    src = fetchurl {
      name = "omp-linux-x64";
      url = "https://github.com/can1357/oh-my-pi/releases/download/v${version}/omp-linux-x64";
      hash = "sha256-/h7EVeOqRTbvyOKLECMRPelLl+fdaMcmlk2t60iKF1M=";
    };

    dontUnpack = true;
    dontBuild = true;
    dontStrip = true;
    nativeBuildInputs = [autoPatchelfHook makeWrapper bun];
    buildInputs = runtimeLibraries;

    installPhase = ''
      runHook preInstall
      install -Dm755 "$src" "$out/bin/omp"
      runHook postInstall
    '';

    # Match upstream's native-addon loading without leaking LD_LIBRARY_PATH
    # into commands run by the agent.
    postFixup = ''
      patchelf --add-needed libstdc++.so.6 "$out/bin/omp"
      # Downloaded Chrome expects FHS libraries; use Nixpkgs' wrapped browser.
      # https://github.com/can1357/oh-my-pi/blob/v18.4.9/packages/coding-agent/src/tools/browser/launch.ts
      wrapProgram "$out/bin/omp" \
        --set-default OMP_NATIVE_LIBRARY_PATH "${lib.makeLibraryPath runtimeLibraries}" \
        --set-default PUPPETEER_EXECUTABLE_PATH "${lib.getExe chromium}"
    '';

    # Bun's ELF version table needs repair after patchelf grows .dynamic.
    # https://github.com/can1357/oh-my-pi/issues/9881
    preInstallCheck = ''
      bun ${ompSource}/scripts/fix-dt-verdef.ts "$out/bin/.omp-wrapped"
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      smokeOutput="$(HOME="$TMPDIR" "$out/bin/omp" --smoke-test)"
      test "$smokeOutput" = "smoke-test: ok"
      test "$(HOME="$TMPDIR" "$out/bin/omp" --version)" = "omp/${version}"
      runHook postInstallCheck
    '';

    meta = {
      description = "Terminal-based coding agent, official prebuilt release";
      homepage = "https://omp.sh";
      changelog = "https://github.com/can1357/oh-my-pi/releases/tag/v${version}";
      license = lib.licenses.mit;
      mainProgram = "omp";
      platforms = ["x86_64-linux"];
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    };
  }
