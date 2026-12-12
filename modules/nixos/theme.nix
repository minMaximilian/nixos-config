{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.stylix.nixosModules.stylix];

  fonts = {
    packages = with pkgs; [
      material-symbols
      material-design-icons
      font-awesome

      inter

      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji

      fira-code
      fira-code-symbols
      nerd-fonts.fira-code
      nerd-fonts.jetbrains-mono
      nerd-fonts.caskaydia-cove
      nerd-fonts.hack
      nerd-fonts.ubuntu-mono
      nerd-fonts.symbols-only
    ];

    fontconfig = {
      defaultFonts = {
        serif = ["Noto Serif"];
        sansSerif = ["Noto Sans"];
        monospace = [(import ../shared/theme.nix).fonts.mono];
        emoji = ["Noto Color Emoji"];
      };
      enable = true;
    };
  };

  stylix = {
    enable = true;
    enableReleaseChecks = false;
    image = ../../assets/wallpaper.png;
    polarity = "dark";
    base16Scheme = "${pkgs.base16-schemes}/share/themes/oxocarbon-dark.yaml";

    cursor = {
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
      size = 16;
    };

    fonts = {
      serif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Serif";
      };
      sansSerif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Sans";
      };
      monospace = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
    };

    fonts.sizes = {
      applications = 12;
      terminal = 14;
      desktop = 12;
      popups = 12;
    };

    opacity = {
      applications = 0.95;
      terminal = 0.9;
      desktop = 0.9;
      popups = 0.9;
    };

    autoEnable = true;
  };
}
