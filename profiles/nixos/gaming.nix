{
  lib,
  pkgs,
  localPackages,
  ...
}: let
  minecraftNativeLibs = import ../../lib/minecraft-libraries.nix {
    inherit pkgs;
    withUdev = true;
  };
  minecraftDev = pkgs.writeShellScriptBin "minecraft-dev" ''
    export LD_LIBRARY_PATH="${lib.makeLibraryPath minecraftNativeLibs}:''${LD_LIBRARY_PATH:-}"
    export JAVA_HOME="${pkgs.temurin-bin-21.home}"
    export JAVA_TOOL_OPTIONS="-Dorg.lwjgl.glfw.libname=libglfw.so ''${JAVA_TOOL_OPTIONS:-}"

    if [ "$#" -eq 0 ]; then
      exec ${pkgs.bashInteractive}/bin/bash
    fi

    exec "$@"
  '';
in {
  programs.java = {
    enable = true;
    package = pkgs.temurin-bin-21;
  };

  # Load PlayStation controller driver for DualSense/DualShock Bluetooth support
  boot.kernelModules = ["hid_playstation"];
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    gamescopeSession.enable = true;
    extraPackages = with pkgs; [gamemode];
  };

  programs.gamemode = {
    enable = true;
    settings.general.renice = 10;
  };
  programs.gamescope.enable = true;
  programs.gamescope.capSysNice = true;

  hardware.steam-hardware.enable = true;

  # Additional udev rules for Bluetooth controller support
  services.udev.extraRules = ''
    # Valve HID devices over bluetooth hidraw
    KERNEL=="hidraw*", KERNELS=="*28DE:*", MODE="0666"
  '';

  environment.systemPackages = with pkgs; [
    localPackages.bedrock-on-linux
    vintagestory
    minecraftDev
    zenity
    mangohud
    protonup-qt
    protontricks
    r2modman
    winetricks
    wineWow64Packages.stable
    lutris
    heroic
  ];

  environment.sessionVariables.STEAM_EXTRA_COMPAT_TOOLS_PATHS = "$HOME/.steam/root/compatibilitytools.d";
}
