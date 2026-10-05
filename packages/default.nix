{
  pkgs,
  inputs ? {},
}: let
  # ponytail: explicit selections keep package provenance visible without an overlay.
  stable =
    if inputs ? nixpkgs-stable
    then import inputs.nixpkgs-stable {inherit (pkgs.stdenv.hostPlatform) system;}
    else pkgs;
in {
  codex = pkgs.callPackage ./codex {};
  omp = pkgs.callPackage ./omp {ompSource = inputs.omp;};
  helium = pkgs.callPackage ./helium {};
  krita = pkgs.callPackage ./krita {};
  vesktop =
    (pkgs.vesktop.override {electron_43 = pkgs.electron_44;})
    .overrideAttrs (pkgs.callPackage ./vesktop {});
  url-privacy = pkgs.callPackage ./url-privacy {};
  qbittorrent-search-plugins = (pkgs.callPackage ./qbittorrent-search-plugins {}).plugins;
  deadlock-mod-manager = pkgs.callPackage ./deadlock-mod-manager {};

  inherit (stable) jujutsu libreoffice;
  graalvm21 =
    if inputs ? nixpkgs-graalvm21 && pkgs.stdenv.hostPlatform.system == "x86_64-linux"
    then (import inputs.nixpkgs-graalvm21 {localSystem = "x86_64-linux";}).graalvm-ce
    else null;
}
