{
  home-manager.users.max = {
    imports = [
      ../../profiles/home/development.nix
      ../../profiles/home/desktop.nix
      ../dual-monitor.nix
    ];
    home.stateVersion = "24.11";
  };
}
