{
  inputs,
  localPackages,
  config,
  pkgs,
  lib,
  ...
}: let
  hmLib = inputs.home-manager.lib.hm;
  user = config.home-manager.users.max;
  solaar = config.programs.solaar.package;
  # Solaar 1.1.20 accepts a model-only entry and attaches the actual device
  # identifiers at runtime. Only non-identifying preferences belong in Nix.
  solaarSeed = pkgs.writeText "whiteforest-solaar-config.yaml" ''
    - "1.1.20"
    - _modelId: "4099C0950000" # G502 X PLUS
      _sensitive:
        hires-scroll-mode: ignore
        hires-smooth-invert: ignore
        hires-smooth-resolution: ignore
      dpi: 1600
      hires-scroll-mode: false
      hires-smooth-invert: false
      hires-smooth-resolution: true
      onboard_profiles: 2
      per-key-lighting: {1: -1, 2: -1, 3: -1, 4: -1, 5: -1, 6: -1, 7: -1, 8: -1}
      report_rate: 1
      rgb_control: 0
      rgb_idle_effect: !LEDEffectSetting {ID: 128, intensity: 50}
      rgb_idle_timeout: 60
      rgb_sleep_timeout: 300
      rgb_startup_animation: !RgbBootEffect {ID: 1, color1: 0x000000, color2: 0x000000}
  '';
  stablePkgs = localPackages.stable;
  pickerQtPlugins = lib.concatMapStringsSep ":" (pkg: "${pkg}/${stablePkgs.qt6.qtbase.qtPluginPrefix}") [
    stablePkgs.qt6Packages.qt6ct
    stablePkgs.qt6Packages.qtstyleplugin-kvantum
  ];
  themedSharePicker = pkgs.writeShellScript "themed-hyprland-share-picker" ''
    export QT_QPA_PLATFORMTHEME=qt6ct
    export QT_PLUGIN_PATH=${lib.escapeShellArg pickerQtPlugins}
    selection=$(${lib.getExe stablePkgs.xdg-desktop-portal-hyprland} "$@") || exit $?
    # The Qt picker stores window IDs as signed ints. XDPH 1.5.0
    # expects an unsigned 32-bit decimal ID instead.
    if [[ $selection =~ ^(\[SELECTION\]r?/window:)(-[1-9][0-9]{0,9})$ ]]; then
      selection="''${BASH_REMATCH[1]}$((BASH_REMATCH[2] & 0xffffffff))"
    fi
    if [[ -n $selection ]]; then
      printf '%s\n' "$selection"
    fi
  '';
in {
  # No persistent queues or spool; keep the workstation's local-only listener.
  services.printing.stateless = true;

  # Reuse Nautilus and Stylix's merged settings without writing them to the
  # user's database. Unmanaged keys remain writable for the current boot.
  programs.dconf.profiles.user.databases = [
    {
      settings = lib.mapAttrs (_: lib.mapAttrs (_: hmLib.gvariant.mkValue)) user.dconf.settings;
      lockAll = true;
    }
  ];

  home-manager.users.max = {
    imports = [
      ../../profiles/home/development.nix
      ../../profiles/home/desktop.nix
      ../dual-monitor.nix
    ];
    dconf.enable = false;
    home.packages = [pkgs.python3Packages.trafilatura];
    # Solaar writes its configuration in place. Seed a private, writable copy
    # on a fresh home, and leave an existing file alone on live switches.
    home.activation.seedSolaarConfig = hmLib.dag.entryAfter ["writeBoundary"] ''
      solaar_dir=${lib.escapeShellArg "${user.xdg.configHome}/solaar"}
      solaar_config="$solaar_dir/config.yaml"
      if [[ ! -e "$solaar_config" && ! -L "$solaar_config" ]]; then
        # The retired bind mount can leave an empty directory owned by root.
        if [[ -d "$solaar_dir" && ! -L "$solaar_dir" && ! -w "$solaar_dir" ]]; then
          run ${lib.getExe' pkgs.coreutils "rmdir"} -- "$solaar_dir"
        fi
        run ${lib.getExe' pkgs.coreutils "install"} -D -m 0600 ${solaarSeed} "$solaar_config"
      fi
    '';
    home.stateVersion = "25.11";
    wayland.windowManager.hyprland.settings.monitor = [
      {
        output = "DP-3";
        mode = "3440x1440@144";
        position = "2560x0";
        scale = 1;
      }
      {
        output = "HDMI-A-1";
        mode = "2560x1440@60";
        position = "0x0";
        scale = 1;
      }
    ];
    # Keep fullscreen video on the existing 8-bit SDR output.
    # https://wiki.hypr.land/configuring/core/config-options/#render
    wayland.windowManager.hyprland.settings.config.render.cm_auto_hdr = 0;
    # Electron fails to import this host's capture buffers (EGL_BAD_MATCH).
    # https://wiki.hypr.land/hypr-ecosystem/user/xdg-desktop-portal-hyprland/#configuration
    wayland.windowManager.hyprland.xdph.settings.screencopy = {
      force_shm = true;
      # The Hyprtoolkit picker introduced in #432 crashes during teardown here.
      # https://github.com/hyprwm/xdg-desktop-portal-hyprland/pull/432
      # Match the fallback picker's Qt ABI so it can load the Stylix theme.
      custom_picker_binary = lib.mkIf (pkgs.xdg-desktop-portal-hyprland.version == "1.5.0") "${themedSharePicker}";
    };
    xdg.configFile."autostart/solaar.desktop".text = ''
      [Desktop Entry]
      Name=Solaar
      Comment=Logitech device manager
      Exec=${lib.getExe solaar} --window=hide
      Icon=solaar
      Terminal=false
      Type=Application
      Categories=Utility;
      StartupNotify=false
    '';
  };
}
