{pkgs, ...}: {
  imports = [
    ./hardware-configuration.nix
    ./storage.nix
    ./proton-drive.nix
    ./feeds.nix
    ./home.nix
    ../../profiles/nixos/workstation.nix
    ../../profiles/nixos/gaming.nix
    ../../users/max/nixos.nix
    ../../modules/nixos/amdgpu.nix
  ];

  programs.solaar.enable = true;
  hardware.opentabletdriver.enable = true;
  hardware.uinput.enable = true;
  boot.kernelModules = ["uinput"];
  boot.kernelPackages = pkgs.linuxPackages_zen;
  # Build the aarch64 Raspberry Pi DNS appliance (../pihole) locally; most
  # paths are substituted, only small derivations run under QEMU.
  boot.binfmt.emulatedSystems = ["aarch64-linux"];
  nix.settings = {
    extra-substituters = ["https://nixos-raspberrypi.cachix.org"];
    extra-trusted-public-keys = ["nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="];
  };
  environment.systemPackages = [
    pkgs.deadlock-mod-manager
    pkgs.teamspeak6-client
    (pkgs.callPackage ../../packages/gamescope-native {
      width = 3440;
      height = 1440;
      refreshRate = 144;
    })
  ];
  networking = {
    hostName = "whiteforest";
    networkmanager = {
      settings.main.no-auto-default = "enp11s0";
      ensureProfiles.profiles.wired = {
        connection = {
          id = "Wired connection 1";
          uuid = "247cc60d-6a8e-3604-8452-ac02a1150f36";
          type = "ethernet";
          interface-name = "enp11s0";
        };
        ipv4.method = "auto";
        ipv6.method = "auto";
      };
    };
    # Read the provider's profile at runtime; it contains the private key.
    wg-quick.interfaces.protonvpn = {
      configFile = "/persist/etc/wireguard/protonvpn.conf";
      autostart = false;
    };
  };
  systemd.services.NetworkManager-ensure-profiles.before = ["NetworkManager-wait-online.service"];
  systemd.services.wg-quick-protonvpn = {
    requires = ["systemd-resolved.service"];
    after = ["systemd-resolved.service"];
    unitConfig.RequiresMountsFor = "/persist/etc/wireguard";
    serviceConfig.UMask = "0077";
  };
  home-manager.users.max.myOptions.claude-code.relocateGlobalConfig = true;
  services.resolved.enable = true;
  system.stateVersion = "25.11";
}
