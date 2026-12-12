{
  inputs,
  system,
}: let
  host = inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    specialArgs = {inherit inputs;};
    modules = [
      ../profiles/nixos/base.nix
      ../users/max/nixos.nix
      {
        system.stateVersion = "24.11";
        home-manager.users.max.home.stateVersion = "24.11";
        fileSystems."/" = {
          device = "none";
          fsType = "tmpfs";
        };
      }
    ];
  };
in
  assert !host.config.programs.hyprland.enable;
  assert !host.config.services.greetd.enable;
  assert !host.config.home-manager.users.max.wayland.windowManager.hyprland.enable;
    builtins.deepSeq host.config.system.build.toplevel.drvPath true
