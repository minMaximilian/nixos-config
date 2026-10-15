{
  config,
  lib,
  pkgs,
  ...
}: let
  localDir = "/mnt/ssd/ProtonDrive";
  stateDir = "/mnt/ssd/proton-drive-sync";
  configFile = "/home/max/.config/rclone/rclone.conf";
  sync = pkgs.writeShellApplication {
    name = "proton-drive-sync";
    runtimeInputs = [pkgs.rclone pkgs.coreutils];
    text = builtins.readFile ./proton-drive-sync.sh;
  };
  syncService = mode: {
    description =
      if mode == "initialize"
      then "Initialize Proton Drive two-way synchronization"
      else "Synchronize the local Proton Drive folder";
    requires = ["proton-drive-storage.service"];
    wants = ["network-online.target"];
    after = ["proton-drive-storage.service" "network-online.target" "mnt-ssd.mount"];
    bindsTo = ["mnt-ssd.mount"];
    unitConfig = {
      RequiresMountsFor = [localDir configFile];
      ConditionPathIsMountPoint = "/mnt/ssd";
      ConditionPathExists = [
        configFile
        "${lib.optionalString (mode == "initialize") "!"}${stateDir}/initialized"
      ];
    };
    environment.HOME = "/home/max";
    serviceConfig = {
      Type = "oneshot";
      User = "max";
      Group = "users";
      UMask = "0077";
      WorkingDirectory = localDir;
      ExecStart = "${lib.getExe sync} ${lib.escapeShellArgs [mode localDir "proton:" stateDir configFile]}";
      # The first download may take hours; SIGINT lets bisync save its state.
      TimeoutStartSec = "infinity";
      TimeoutStopSec = "2min";
      KillSignal = "SIGINT";
    };
  };
in {
  environment.systemPackages = [pkgs.rclone];
  fileSystems."/mnt/ssd".options = ["x-systemd.device-bound"];

  home-manager.users.max = {config, ...}: {
    home.file."ProtonDrive".source = config.lib.file.mkOutOfStoreSymlink localDir;
  };

  # Local files must be usable without credentials, network, or a running sync.
  systemd.services.proton-drive-storage = {
    description = "Prepare the local Proton Drive folder on the SATA SSD";
    wantedBy = ["mnt-ssd.mount"];
    bindsTo = ["mnt-ssd.mount"];
    after = ["mnt-ssd.mount"];
    unitConfig.ConditionPathIsMountPoint = "/mnt/ssd";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      WorkingDirectory = "/mnt/ssd";
    };
    path = [pkgs.coreutils pkgs.util-linux];
    script = ''
      set -eu
      # A source-filtered findmnt can match a filesystem hidden by an overmount.
      if [ "$(stat -c %d .)" != "$(stat -Lc %r ${lib.escapeShellArg config.fileSystems."/mnt/ssd".device})" ] ||
        [ "$(findmnt --noheadings --output FSTYPE --target .)" != ext4 ]; then
        echo "Refusing to prepare Proton Drive: the expected ext4 SSD is not mounted" >&2
        exit 1
      fi
      # Relative paths stay on this filesystem if the mount is detached.
      test ! -L ProtonDrive
      test ! -L proton-drive-sync
      install -d -m 0700 -o max -g users ProtonDrive proton-drive-sync
    '';
  };

  # Initialization is deliberate and never repeated automatically after errors.
  systemd.services.proton-drive-sync-initialize = syncService "initialize";
  systemd.services.proton-drive-sync = syncService "sync";
  systemd.timers.proton-drive-sync = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitInactiveSec = "15min";
      Unit = "proton-drive-sync.service";
    };
  };
}
