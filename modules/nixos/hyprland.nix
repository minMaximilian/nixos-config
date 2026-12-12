{pkgs, ...}: {
  services.greetd = {
    enable = true;
    settings.default_session.command = "${pkgs.uwsm}/bin/uwsm start hyprland-uwsm.desktop";
  };
  security.pam.services.greetd.enableGnomeKeyring = true;
  services.dbus.enable = true;

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    package = pkgs.hyprland;
    portalPackage = pkgs.xdg-desktop-portal-hyprland;
  };

  xdg.portal = {
    enable = true;
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
    config = {
      common.default = ["gtk"];
      hyprland.default = ["hyprland" "gtk"];
    };
  };

  # Like the main portal, refuse late D-Bus activation after logout.
  systemd.user.services.xdg-desktop-portal-hyprland = {
    overrideStrategy = "asDropin";
    requisite = ["graphical-session.target"];
  };

  environment.sessionVariables = {
    XDG_SESSION_TYPE = "wayland";
    XDG_CURRENT_DESKTOP = "Hyprland";
    XDG_SESSION_DESKTOP = "Hyprland";
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    QT_QPA_PLATFORM = "wayland";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    GDK_BACKEND = "wayland";

    GDK_SCALE = "1";
    QT_AUTO_SCREEN_SCALE_FACTOR = "1";
    NIXOS_SCALE = "1.0";
  };
}
