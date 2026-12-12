{
  config,
  pkgs,
  localPackages,
  ...
}: {
  imports = [
    ../../modules/home/core/git
    ../../modules/home/core/git-hooks
    ../../modules/home/core/fish
    ../../modules/home/core/neovim
    ../../modules/home/core/zellij
  ];
  myOptions = {
    git.enable = true;
    git-hooks.enable = true;
    fish.enable = true;
    neovim.enable = true;
    zellij.enable = true;
  };

  home.packages = [pkgs.kakoune pkgs.nodejs_24];
  programs.git.settings.core.editor = "nvim";
  programs.btop = {
    enable = true;
    settings = {
      vim_keys = true;
      rounded_corners = true;
      graph_symbol = "braille";
      update_ms = 1000;
    };
  };

  programs.jujutsu = {
    enable = true;
    package = localPackages.jujutsu;
    settings = {
      user = {inherit (config.programs.git.settings.user) email name;};
      ui.editor = "nvim";
      git.push = "origin";
      remotes.origin.auto-track-bookmarks = "*";
    };
  };
}
