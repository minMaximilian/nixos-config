{
  pkgs,
  localPackages,
  ...
}: let
  inherit (localPackages) helium url-privacy;
  openBrowserLink = pkgs.writeShellScript "helium-open-link" ''
    if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
      # Select the first Helium window, not Chromium's last-focused popup/app.
      # https://issues.chromium.org/issues/546631293
      ${pkgs.hyprland}/bin/hyprctl dispatch 'hl.dsp.focus({ window = "class:^helium$" })' >/dev/null
    fi
    exec ${helium}/bin/helium "$@"
  '';

  openPrivateUrl = pkgs.writeShellScript "open-private-url" ''
    if [ "$#" -eq 0 ]; then
      exec ${helium}/bin/helium
    fi

    # Desktop %u may supply a local path instead of a file URI.
    shopt -s nocasematch
    case "$1" in
      http:*|https:*) exec ${url-privacy}/bin/url-privacy open --browser ${openBrowserLink} "$1" ;;
      /*|file:*|about:*) exec ${helium}/bin/helium -- "$1" ;;
      *) exit 1 ;;
    esac
  '';

  clipboardSanitizer = pkgs.writeShellScript "sanitize-clipboard-url" ''
    cleaned="$(${url-privacy}/bin/url-privacy clipboard)"
    if [ -n "$cleaned" ]; then
      printf '%s' "$cleaned" | ${pkgs.wl-clipboard}/bin/wl-copy
    fi
  '';
in {
  home.packages = [helium url-privacy pkgs.wl-clipboard];

  xdg.desktopEntries.helium = {
    name = "Browser";
    genericName = "Web Browser";
    exec = "${openPrivateUrl} %u";
    icon = "helium";
    terminal = false;
    categories = ["Network" "WebBrowser"];
    mimeType = ["text/html" "x-scheme-handler/http" "x-scheme-handler/https"];
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "helium.desktop";
      "x-scheme-handler/http" = "helium.desktop";
      "x-scheme-handler/https" = "helium.desktop";
      "x-scheme-handler/about" = "helium.desktop";
      "x-scheme-handler/unknown" = "helium.desktop";
    };
  };

  systemd.user.services.url-privacy-clipboard = {
    Unit = {
      Description = "Remove tracking parameters from copied URLs";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };

    Service = {
      Type = "simple";
      ExecStart = "${pkgs.wl-clipboard}/bin/wl-paste --type text --watch ${clipboardSanitizer}";
      Restart = "on-failure";
      RestartSec = 1;
    };

    Install.WantedBy = ["graphical-session.target"];
  };
}
