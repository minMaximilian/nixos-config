{
  config,
  localPackages,
  pkgs,
  inputs,
  ...
}: let
  colors = config.lib.stylix.colors;
  fonts = config.stylix.fonts;
in {
  imports = [inputs.nixcord.homeModules.nixcord];
  # Let Chromium stop before its helpers: https://issues.chromium.org/issues/580525223
  systemd.user.services.autostart-vesktop.Service.ExecStop = pkgs.writeShellScript "stop-vesktop-before-helpers" ''
    if [[ -n ''${MAINPID-} ]]; then
      exec ${pkgs.util-linux}/bin/kill --timeout 5000 0 --signal TERM "$MAINPID"
    fi
  '';
  stylix.targets.nixcord.enable = false;
  programs.nixcord = {
    enable = true;
    discord.enable = false;
    vesktop.enable = true;
    vesktop.package = localPackages.vesktop;
    config.useQuickCss = true;
    config.plugins = {
      clearUrls.enable = true;
      anonymiseFileNames.enable = true;
      noBlockedMessages.enable = true;
      betterSessions.enable = true;
      crashHandler.enable = true;
      permissionsViewer.enable = true;
      relationshipNotifier.enable = true;
      validUser.enable = true;
      voiceDownload.enable = true;
      webContextMenus.enable = true;
      fixSpotifyEmbeds.enable = true;
      webScreenShareFixes.enable = true;
      unsuppressEmbeds.enable = true;
      volumeBooster.enable = true;
    };
    quickCss = ''
      @import url('https://raw.githubusercontent.com/imbypass/base16-discord/refs/heads/main/base16.css');

      :root {
        --font: "${fonts.sansSerif.name}";
        --font-code: "${fonts.monospace.name}";

        --base00: #${colors.base00};
        --base01: #${colors.base01};
        --base02: #${colors.base02};
        --base03: #${colors.base03};
        --base04: #${colors.base04};
        --base05: #${colors.base05};
        --base06: #${colors.base06};
        --base07: #${colors.base07};
        --base08: #${colors.base08};
        --base09: #${colors.base09};
        --base0A: #${colors.base0A};
        --base0B: #${colors.base0B};
        --base0C: #${colors.base0C};
        --base0D: #${colors.base0D};
        --base0E: #${colors.base0E};
        --base0F: #${colors.base0F};
      }
    '';
  };
}
