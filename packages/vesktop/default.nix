{
  lib,
  libva,
  xdg-utils,
}: _final: old: {
  postFixup =
    (old.postFixup or "")
    + ''
      wrapProgram $out/bin/vesktop \
        --set-default NIXOS_OZONE_WL 1 \
        --add-flags "--disable-features=WebRtcAllowInputVolumeAdjustment" \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [libva]} \
        --prefix PATH : ${lib.makeBinPath [xdg-utils]}
    '';
}
