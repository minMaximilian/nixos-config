{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (lib.generators) mkLuaInline;
  toLua = lib.generators.toLua {};

  theme = import ../../../shared/theme.nix;
  homeBin = "${config.home.profileDirectory}/bin";
  noctalia = "${homeBin}/noctalia";
  wpctl = "${pkgs.wireplumber}/bin/wpctl";
  # Keep Ghostty and its Zellij children out of the compositor's service.
  terminal = "${pkgs.uwsm}/bin/uwsm app -- ${homeBin}/ghostty";

  # Hyprland's Lua API: https://wiki.hypr.land/Configuring/Start/
  bind = keys: dispatcher: {_args = [keys (mkLuaInline dispatcher)];};
  exec = command: "hl.dsp.exec_cmd(${toLua command})";
  workspaceKeys = map toString (lib.range 0 9);

  sessionVariables = "DISPLAY WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP XDG_SESSION_TYPE NIXOS_OZONE_WL PATH XDG_DATA_DIRS";
  startupCommands = [
    "systemctl --user import-environment ${sessionVariables}"
    "dbus-update-activation-environment --systemd ${sessionVariables}"
    "${pkgs.uwsm}/bin/uwsm finalize"
  ];
in {
  wayland.windowManager.hyprland = {
    enable = true;
    systemd.enable = false;
    package = pkgs.hyprland;
    configType = "lua";
    settings = {
      monitor = lib.mkDefault [
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
        }
      ];

      on = {
        _args = [
          "hyprland.start"
          (mkLuaInline ''
            function()
            ${lib.concatMapStrings (command: "  hl.exec_cmd(${toLua command})\n") startupCommands}  hl.dispatch(hl.dsp.focus({ workspace = 1 }))
            end'')
        ];
      };

      window_rule = [
        {
          match.class = "^steam$";
          workspace = "1 silent";
        }
        {
          match.class = "^vesktop$";
          workspace = "2 silent";
          scroll_mouse = 2.0;
          scroll_touchpad = 2.0;
        }
        {
          match.class = "^helium$";
          workspace = "3 silent";
        }
        {
          match.class = "^sonora$";
          workspace = "4 silent";
        }
        {
          match.class = "^gamescope$";
          fullscreen = true;
          idle_inhibit = "focus";
        }
        {
          match.class = "^solaar$";
          workspace = "special:solaar silent";
        }
      ];

      env = {_args = ["QT_QPA_PLATFORMTHEME" "qt5ct"];};

      config = {
        animations.enabled = false;

        dwindle = {
          force_split = 2;
          preserve_split = true;
        };

        decoration = {
          rounding = 0;
          active_opacity = 1.0;
          inactive_opacity = theme.opacity.inactive;
          dim_inactive = false;

          blur.enabled = false;
          shadow.enabled = false;
        };

        general = {
          gaps_in = 3;
          gaps_out = 3;
          border_size = theme.borderWidth;
          layout = "dwindle";
        };

        input = {
          kb_layout = "us";
          follow_mouse = 1;
          repeat_rate = 30;
          repeat_delay = 300;
          kb_options = "ctrl:nocaps";
          accel_profile = "flat";
          sensitivity = 0;
          scroll_factor = 1.0;

          touchpad = {
            natural_scroll = false;
            disable_while_typing = true;
          };
        };

        misc = {
          disable_splash_rendering = true;
          disable_hyprland_logo = true;
          force_default_wallpaper = 0;
          vrr = 0;
        };

        debug.vfr = true;

        ecosystem.no_update_news = true;
      };

      layer_rule =
        map (namespace: {
          match.namespace = namespace;
          blur = true;
          ignore_alpha = 0.69;
        }) [
          "notifications"
          "launcher"
          "lockscreen"
        ];

      workspace_rule = [
        {
          workspace = "w[tv1]";
          gaps_out = 0;
          gaps_in = 0;
        }
        {
          workspace = "f[1]";
          gaps_out = 0;
          gaps_in = 0;
        }
      ];

      bind =
        [
          (bind "SUPER + Q" (exec terminal))
          (bind "SUPER + Space" (exec "${noctalia} msg panel-toggle launcher"))
          (bind "SUPER + SHIFT + Space" (exec "${noctalia} msg panel-toggle launcher"))
          (bind "SUPER + ALT + Space" (exec "${noctalia} msg panel-toggle session"))

          (bind "SUPER + C" "hl.dsp.window.close()")
          (bind "SUPER + F" ''hl.dsp.window.fullscreen({ mode = "fullscreen" })'')
          (bind "SUPER + Escape" (exec "${noctalia} msg session lock"))

          (bind "Print" (exec "grimblast --notify copy area"))
          (bind "SUPER + S" (exec "grimblast --notify save area ~/Pictures/Screenshots/$(date +'%Y-%m-%d_%H-%M-%S').png"))
          (bind "SUPER + SHIFT + S" (exec "grimblast --notify save active ~/Pictures/Screenshots/$(date +'%Y-%m-%d_%H-%M-%S').png"))
          (bind "SUPER + ALT + S" (exec "grimblast --notify copy area"))
        ]
        ++ lib.concatLists (lib.mapAttrsToList (key: direction: [
            (bind "SUPER + ${key}" ''hl.dsp.focus({ direction = "${direction}" })'')
            (bind "SUPER + ALT + ${key}" ''hl.dsp.workspace.move({ monitor = "${direction}" })'')
          ]) {
            h = "l";
            j = "d";
            k = "u";
            l = "r";
          })
        ++ [
          (bind "SUPER + CTRL + h" "hl.dsp.window.resize({ x = -20, y = 0, relative = true })")
          (bind "SUPER + CTRL + j" "hl.dsp.window.resize({ x = 0, y = 20, relative = true })")
          (bind "SUPER + CTRL + k" "hl.dsp.window.resize({ x = 0, y = -20, relative = true })")
          (bind "SUPER + CTRL + l" "hl.dsp.window.resize({ x = 20, y = 0, relative = true })")

          (bind "SUPER + left" ''hl.dsp.window.move({ direction = "l" })'')
          (bind "SUPER + right" ''hl.dsp.window.move({ direction = "r" })'')
          (bind "SUPER + up" ''hl.dsp.window.move({ direction = "u" })'')
          (bind "SUPER + down" ''hl.dsp.window.move({ direction = "d" })'')
          (bind "SUPER + SHIFT + h" ''hl.dsp.window.move({ monitor = "l" })'')
          (bind "SUPER + SHIFT + l" ''hl.dsp.window.move({ monitor = "r" })'')
          (bind "SUPER + SHIFT + k" ''hl.dsp.window.move({ direction = "u" })'')
          (bind "SUPER + SHIFT + j" ''hl.dsp.window.move({ direction = "d" })'')
        ]
        ++ lib.concatMap (monitor: let
          key = toString (monitor + 1);
          id = toString monitor;
        in [
          (bind "SUPER + ALT + ${key}" "hl.dsp.focus({ monitor = ${id} })")
          (bind "SUPER + ALT + SHIFT + ${key}" "hl.dsp.window.move({ monitor = ${id} })")
          (bind "SUPER + ALT + CTRL + ${key}" "hl.dsp.workspace.move({ workspace = ${key}, monitor = ${id} })")
        ]) [0 1 2]
        ++ lib.concatMap (workspace: [
          (bind "SUPER + ${workspace}" "hl.dsp.focus({ workspace = ${workspace} })")
          (bind "SUPER + SHIFT + ${workspace}" "hl.dsp.window.move({ workspace = ${workspace}, follow = false })")
        ])
        workspaceKeys
        ++ [
          (bind "XF86AudioRaiseVolume" (exec "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%+"))
          (bind "XF86AudioLowerVolume" (exec "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
          (bind "XF86AudioMute" (exec "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle"))

          (bind "SUPER + equal" (exec "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%+"))
          (bind "SUPER + minus" (exec "${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
          (bind "SUPER + m" (exec "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle"))

          (bind "SUPER + ALT + p" (exec "pavucontrol"))
          (bind "SUPER + ALT + q" (exec "qpwgraph"))
          (bind "SUPER + ALT + e" (exec "easyeffects"))

          (bind "SUPER + V" (exec "${noctalia} msg panel-toggle clipboard"))
          (bind "SUPER + SHIFT + V" (exec "${noctalia} msg panel-toggle clipboard"))
        ];
    };

    # Auto-tick "Allow restore token" so the share picker doesn't reappear
    # repeatedly during a Discord screen share.
    # https://wiki.hypr.land/hypr-ecosystem/user/xdg-desktop-portal-hyprland/#configuration
    xdph.settings.screencopy.allow_token_by_default = true;
  };
}
