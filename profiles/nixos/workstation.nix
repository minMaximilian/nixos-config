{
  config,
  pkgs,
  ...
}: {
  imports = [
    ./base.nix
    ../../modules/nixos/agents.nix
    ../../modules/nixos/hyprland.nix
    ../../modules/nixos/theme.nix
  ];

  services.pulseaudio.enable = false;

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    audio.enable = true;
    wireplumber.enable = true;
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    # BlueZ 5.87 ignores `Enable` and `ClassicBondedOnly` in main.conf's
    # [General]; the latter belongs to input.conf below.
    # https://github.com/bluez/bluez/blob/5.87/src/main.conf
    settings.General.ControllerMode = "dual";
    input.General = {
      # Allow Bluetooth HID devices (controllers) without classic bonding
      ClassicBondedOnly = false;
      UserspaceHID = false;
      IdleTimeout = 0;
    };
  };

  services.blueman.enable = true;
  services.printing.enable = true;
  services.bootvine.enable = true;

  environment.systemPackages = with pkgs; [
    config.services.bootvine.package
    ffmpeg
    bluez-tools
    pavucontrol
    pulseaudio
    qpwgraph
    easyeffects
  ];
  environment.pathsToLink = ["/share/xdg-desktop-portal" "/share/applications"];
  nix.settings = {
    extra-substituters = ["https://sonora.cachix.org"];
    extra-trusted-public-keys = ["sonora.cachix.org-1:qbPeDsvZPbwUWHpQS5Oe0bjz5oHAVscHem+MCzwrc9Q="];
  };
  programs.dconf.enable = true;
}
