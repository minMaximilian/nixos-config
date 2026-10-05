{
  lib,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpm_11,
  xdg-utils,
}: final: old: {
  version = "1.6.7-unstable-2026-09-21";
  src = fetchFromGitHub {
    owner = "Vencord";
    repo = "Vesktop";
    rev = "0ead609c431ac1581489723a3af69b612740774b";
    hash = "sha256-xpxX3EtTjY9UAFX/iv0de0CJjqBxi/QO8y+RmJC21wA=";
  };
  pnpmDeps = fetchPnpmDeps {
    inherit (final) pname version src patches;
    pnpm = pnpm_11;
    fetcherVersion = 4;
    hash = "sha256-xfBQTFtkyDB9TicELtq02scxzrD+pUc27//T8W2qEYk=";
  };
  postFixup =
    (old.postFixup or "")
    + ''
      wrapProgram $out/bin/vesktop \
        --set-default NIXOS_OZONE_WL 1 \
        --set-default ELECTRON_OZONE_PLATFORM_HINT auto \
        --add-flags "--disable-features=WebRtcAllowInputVolumeAdjustment" \
        --prefix PATH : ${lib.makeBinPath [xdg-utils]}
    '';
}
