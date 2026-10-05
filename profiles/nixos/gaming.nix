{pkgs, ...}: {
  imports = [
    ../../modules/nixos/games/steam.nix
    ../../modules/nixos/games/prism-launcher.nix
  ];
  environment.systemPackages = [pkgs.vintagestory];
  myOptions.steam.enable = true;
  myOptions.prismLauncher.enable = true;
}
