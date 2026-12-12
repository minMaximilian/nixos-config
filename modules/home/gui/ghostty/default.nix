{
  config,
  lib,
  pkgs,
  ...
}: let
  theme = import ../../../shared/theme.nix;
  zellij = "${config.home.profileDirectory}/bin/zellij";
  withZellij = config.myOptions.zellij.enable or false;
in {
  programs.ghostty = {
    enable = true;
    settings =
      {
        font-family = theme.fonts.mono;
        font-size = theme.fonts.size.small;
        font-feature = [
          "calt"
          "liga"
          "dlig"
        ];

        window-padding-x = theme.padding.large;
        window-padding-y = theme.padding.large;
        window-decoration = false;
        window-theme = "dark";

        confirm-close-surface = false;
        macos-option-as-alt = true;
        mouse-hide-while-typing = true;
        shell-integration-features = "no-cursor";
        cursor-style = "block";
        cursor-style-blink = false;
        unfocused-split-opacity = theme.opacity.background;
      }
      // lib.optionalAttrs withZellij {
        command = "${zellij} attach --index 0 --create";
      };
  };

  systemd.user.services.ghostty-zellij-shutdown = lib.mkIf withZellij {
    Unit = {
      Description = "Close Zellij sessions before stopping Ghostty scopes";
      X-SwitchMethod = "keep-old";
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.coreutils}/bin/true";
      # The command sends requests asynchronously; wait for the servers to exit.
      ExecStop = pkgs.writeShellScript "ghostty-zellij-shutdown" ''
        while output=$(${zellij} kill-all-sessions --yes 2>&1); do
          ${pkgs.coreutils}/bin/sleep 0.1
        done
        if [[ $output != "No active zellij sessions found." ]]; then
          printf '%s\n' "$output" >&2
          exit 1
        fi
      '';
      TimeoutStopSec = "5s";
    };
    Install.WantedBy = ["default.target"];
  };

  # Shutdown reverses startup ordering. This also covers PID-named transient scopes.
  xdg.configFile."systemd/user/app-ghostty-surface-transient-.scope.d/zellij-shutdown.conf" = lib.mkIf withZellij {
    text = ''
      [Unit]
      Before=ghostty-zellij-shutdown.service

      [Scope]
      TimeoutStopSec=10s
    '';
  };

  xdg.desktopEntries.ghostty = {
    name = "Terminal";
    genericName = "Terminal Emulator";
    exec = "ghostty";
    icon = "com.mitchellh.ghostty";
    terminal = false;
    categories = ["System" "TerminalEmulator"];
  };
}
