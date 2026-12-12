{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.myOptions.git-hooks;
  formattersCfg = config.myOptions.formatters;
  templateDir = "${config.xdg.configHome}/git/templates";

  preCommitScript = import ./pre-commit.nix {
    inherit lib;
    inherit (formattersCfg) systemFormatters verbose;
  };

  hookTemplate = pkgs.writeTextFile {
    name = "git-hook-templates";
    destination = "/hooks/pre-commit";
    executable = true;
    text = preCommitScript;
  };
in {
  imports = [./formatters.nix ./fish.nix];
  options.myOptions.git-hooks = {
    enable = mkEnableOption "Global git hooks";
  };

  config = mkIf cfg.enable {
    xdg.configFile."git/templates".source = hookTemplate;

    # Home Manager only writes git/config when programs.git is enabled.
    programs.git.settings = mkIf config.programs.git.enable {init.templateDir = templateDir;};
    home.sessionVariables = mkIf (!config.programs.git.enable) {GIT_TEMPLATE_DIR = templateDir;};

    home.file.".editorconfig".source = ./files/editorconfig;

    home.packages = with pkgs; [
      alejandra
      go
      black
      rustfmt
      shfmt
      yamlfmt
      taplo
      stylua
      prettier
    ];
  };
}
