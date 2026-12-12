{
  config,
  lib,
  ...
}: let
  # Linked worktrees share hooks. Never write into a custom hook manager.
  locate = ''
    set -l hooks (git rev-parse --git-path hooks); or return 1
    if git config --get core.hooksPath >/dev/null
      echo "Refusing to modify a custom core.hooksPath" >&2
      return 1
    end
  '';
  rename = from: to:
    locate
    + ''
      if test -e "$hooks/${to}"; or test -L "$hooks/${to}"
        echo "Refusing to replace $hooks/${to}" >&2
        return 1
      end
      mv "$hooks/${from}" "$hooks/${to}"
    '';
in {
  config = lib.mkIf (config.myOptions.git-hooks.enable && config.programs.fish.enable) {
    programs.fish.functions = {
      git-init-hooks =
        locate
        + ''
          set -l template_dir "$GIT_TEMPLATE_DIR"
          if test -z "$template_dir"
            set template_dir (git config --get init.templateDir)
          end
          if test -z "$template_dir"
            set template_dir ${lib.escapeShellArg "${config.xdg.configHome}/git/templates"}
          end
          mkdir -p "$hooks"; or return 1
          install -m 755 "$template_dir/hooks/pre-commit" "$hooks/pre-commit"
        '';
      git-disable-hooks = rename "pre-commit" "pre-commit.disabled";
      git-enable-hooks = rename "pre-commit.disabled" "pre-commit";
    };
    programs.fish.shellAbbrs = {
      gih = "git-init-hooks";
      gdh = "git-disable-hooks";
      geh = "git-enable-hooks";
    };
  };
}
