{
  pkgs,
  inputs,
}: let
  stable = inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in {
  inherit stable;
  codex = pkgs.callPackage ./codex {};
  opencode = pkgs.callPackage ./opencode {};
  ghidra-inspect-mcp = pkgs.callPackage ./ghidra-inspect-mcp {};
  rea = pkgs.callPackage ./rea {};
  helium = pkgs.callPackage ./helium {};
  reolink = pkgs.callPackage ./reolink {};
  rss-archive-proxy = pkgs.callPackage ./rss-archive-proxy {};
  sonora = inputs.sonora.packages.${pkgs.stdenv.hostPlatform.system}.default;
  statlocker-companion = pkgs.callPackage ./statlocker-companion {};
  bedrock-on-linux = inputs.bedrock-on-linux.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
    postFixup =
      (old.postFixup or "")
      + ''
        # Open host applications outside steam-run's private /tmp namespace.
        wrapProgram "$out/bin/bedrock-on-linux" \
          --set NIXOS_XDG_OPEN_USE_PORTAL 1
      '';
  });
  vesktop = pkgs.vesktop.overrideAttrs (pkgs.callPackage ./vesktop {});
  url-privacy = pkgs.callPackage ./url-privacy {};
  qbittorrent-search-plugins = (pkgs.callPackage ./qbittorrent-search-plugins {}).plugins;
  inherit (stable) jujutsu;
  graalvm17 = pkgs.graalvmPackages.graalvm-oracle_17;
}
