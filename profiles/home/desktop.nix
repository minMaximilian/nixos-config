{
  config,
  lib,
  pkgs,
  localPackages,
  ...
}: {
  imports = [
    ../../modules/home/gui/autostart
    ../../modules/home/gui/discord
    ../../modules/home/gui/ghostty
    ../../modules/home/gui/helium
    ../../modules/home/gui/hyprland
    ../../modules/home/gui/lockscreen
    ../../modules/home/gui/prism-launcher
    ../../modules/home/gui/qbittorrent
    ../../modules/home/gui/noctalia
  ];

  home.packages =
    (with pkgs; [
      aseprite
      blockbench
      file-roller # Nautilus archive support
      gimp
      grim
      grimblast
      komikku
      krita
      libreoffice
      nautilus
      obsidian
      protonmail-desktop
      ryubing
      signal-desktop
      slurp
      tauon
      unrar
      vlc
      xournalpp
    ])
    ++ [localPackages.reolink localPackages.sonora localPackages.statlocker-companion];

  xdg.userDirs.pictures = "${config.home.homeDirectory}/Pictures";
  home.file."Pictures/Screenshots/.keep".text = "";

  dconf.settings."org/gnome/nautilus/preferences" = {
    default-folder-viewer = "list-view";
    show-hidden-files = true;
  };

  xdg.enable = true;
  xdg.mimeApps.enable = true;
  xdg.mimeApps.defaultApplications."x-scheme-handler/obsidian" = ["obsidian.desktop"];
  xdg.desktopEntries = {
    nautilus = {
      name = "Files";
      genericName = "File Manager";
      exec = "nautilus %U";
      icon = "org.gnome.Nautilus";
      terminal = false;
      categories = ["System" "FileManager"];
      mimeType = ["inode/directory"];
    };
    obsidian = {
      name = "Notes";
      genericName = "Knowledge Base";
      exec = "obsidian %U";
      icon = "obsidian";
      terminal = false;
      categories = ["Office" "TextEditor"];
      mimeType = ["x-scheme-handler/obsidian"];
    };
    protonmail-desktop = {
      name = "Mail";
      genericName = "Email Client";
      exec = "proton-mail %U";
      icon = "proton-mail";
      terminal = false;
      categories = ["Network" "Email"];
    };
    signal-desktop = {
      name = "Messages";
      genericName = "Encrypted Messenger";
      exec = "signal-desktop %U";
      icon = "signal-desktop";
      terminal = false;
      categories = ["Network" "InstantMessaging"];
    };
  };

  programs.obs-studio.enable = true;
  services.gnome-keyring = {
    enable = true;
    components = ["secrets"];
  };
  # Upstream's generated handler points at the unwrapped ELF inside the AppImage.
  xdg.dataFile."applications/statlocker-companion-handler.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Statlocker Companion
    Exec=${lib.getExe localPackages.statlocker-companion} %u
    NoDisplay=true
    Terminal=false
    MimeType=x-scheme-handler/statlocker-desktop;
  '';
  xdg.mimeApps.defaultApplications."x-scheme-handler/statlocker-desktop" = ["statlocker-companion-handler.desktop"];
  home.sessionVariables._JAVA_AWT_WM_NONREPARENTING = "1";
  home.pointerCursor.enable = true;
  programs.zellij = lib.mkIf (config.stylix.enable && config.stylix.targets.zellij.enable) {
    # Stylix defines `default`; pin it so Zellij cannot switch to the bundled `default-light`.
    settings.theme = "default";
    # Zellij 0.46 uses this for hovered tabs and alternating tabs in simplified UI.
    # Stylix's fallback uses the same color for the label and its background.
    themes.stylix.themes.default.ribbon_hover = with config.lib.stylix.colors.withHashtag; {
      base = base05;
      background = base01;
      emphasis_0 = base05;
      emphasis_1 = base09;
      emphasis_2 = base0D;
      emphasis_3 = base08;
    };
  };
  # adw-gtk3 6.5's GTK4 stylesheet bypasses Stylix's named accent colors.
  # Keep GTK3's stylesheet unchanged: https://github.com/nix-community/stylix/issues/2472
  xdg.configFile."gtk-4.0/gtk.css".source =
    lib.mkIf (
      config.stylix.enable
      && config.stylix.targets.gtk.enable
      && config.gtk.theme.name == "adw-gtk3"
      && config.gtk.theme.package.version == "6.5"
    ) (lib.mkForce (pkgs.runCommandLocal "stylix-gtk4.css" {} ''
      cat ${config.xdg.configFile."gtk-3.0/gtk.css".source} > "$out"
      cat >> "$out" <<'CSS'

      window {
        --accent-color: @accent_color;
        --accent-bg-color: @accent_bg_color;
        --accent-fg-color: @accent_fg_color;
      }
      CSS
    ''));
  stylix = {
    enableReleaseChecks = false;
    # Stylix's Hyprland target otherwise starts hyprpaper without a wallpaper.
    targets.hyprland.hyprpaper.enable = lib.mkForce false;
    targets.hyprpaper.enable = lib.mkForce false;
    targets.vesktop.enable = false;
    # The v1 target writes tui.json settings and theme definitions; OpenCode 2 uses cli.json.
    # Re-enable when https://github.com/nix-community/stylix/pull/2268 has a v2 successor.
    targets.opencode.enable = false;
    # Rofi is not installed; the target still sets the renamed
    # `programs.rofi.font` option and triggers an evaluation warning.
    targets.rofi.enable = false;
  };
}
