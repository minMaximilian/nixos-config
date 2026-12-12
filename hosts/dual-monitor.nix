{lib, ...}: {
  wayland.windowManager.hyprland.settings.workspace_rule = lib.mkAfter (
    [
      {
        workspace = "0";
        monitor = "1";
        default = true;
      }
    ]
    ++ map (workspace: {
      workspace = toString workspace;
      monitor = "0";
    }) (lib.range 1 10)
  );
  programs.noctalia.settings.bar.main.monitor."DP-3" = {
    match = "DP-3";
    padding = 24;
    widget_spacing = 12;
    scale = 1.05;
  };
}
