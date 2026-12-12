{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.myOptions.claude-code) relocateGlobalConfig;
in {
  options.myOptions.claude-code.relocateGlobalConfig =
    lib.mkEnableOption "storing .claude.json inside the .claude directory";

  config = {
    home.packages = [
      (
        if relocateGlobalConfig
        then
          pkgs.writeShellScriptBin "claude" ''
            # Explicitly setting the normal directory moves global state into it.
            export CLAUDE_CONFIG_DIR="''${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
            exec ${lib.getExe pkgs.claude-code} "$@"
          ''
        else pkgs.claude-code
      )
    ];

    home.sessionVariables = lib.mkIf relocateGlobalConfig {
      CLAUDE_CONFIG_DIR = "${config.home.homeDirectory}/.claude";
    };
  };
}
