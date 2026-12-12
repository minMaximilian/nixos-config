{
  config,
  pkgs,
  localPackages,
  lib,
  ...
}: let
  homeBin = "${config.home.profileDirectory}/bin";
  applications = {
    helium = "${homeBin}/helium";
    steam = "/run/current-system/sw/bin/steam";
    vesktop = "${homeBin}/vesktop";
    sonora = lib.getExe localPackages.sonora;
  };

  waitForDesktop = ''
    for _ in $(${pkgs.coreutils}/bin/seq 1 200); do
      if ${pkgs.systemd}/bin/busctl --user --timeout=500ms call org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop org.freedesktop.DBus.Properties Get ss org.freedesktop.portal.FileChooser version >/dev/null 2>&1; then
        break
      fi

      ${pkgs.coreutils}/bin/sleep 0.1
    done
  '';

  mkLauncher = name: command:
    pkgs.writeShellScript "launch-${name}-after-desktop" ''
      ${waitForDesktop}
      exec ${command}
    '';

  mkAppService = name: command: {
    Unit = {
      Description = "Autostart ${name}";
      PartOf = ["graphical-session.target"];
      After = [
        "graphical-session.target"
        "xdg-desktop-portal.service"
        "xdg-desktop-portal-gtk.service"
      ];
      Wants = ["xdg-desktop-portal.service"];
      X-SwitchMethod = "keep-old";
    };

    Service = {
      Type = "exec";
      # systemd remembers this session's launch, even after the app exits.
      RemainAfterExit = true;
      ExecStart = mkLauncher name command;
      Environment = [
        "NIXOS_OZONE_WL=1"
      ];
    };

    Install.WantedBy = ["graphical-session.target"];
  };
in {
  systemd.user.services = lib.mapAttrs' (name: command:
    lib.nameValuePair "autostart-${name}" (mkAppService name command))
  applications;
}
