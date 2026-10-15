{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../modules/nixos/preservation
    ../../users/max/persistence.nix
    ../../users/max/passwords.nix
  ];

  fileSystems."/" = lib.mkForce {
    device = "none";
    fsType = "tmpfs";
    options = ["defaults" "size=8G" "mode=755"];
  };
  fileSystems."/state" = {
    device = "/dev/disk/by-uuid/b41e5b4b-5020-4c15-bd40-0f78d2c8e237";
    fsType = "ext4";
    neededForBoot = true;
  };
  fileSystems."/nix" = {
    device = "/state/nix";
    fsType = "none";
    options = ["bind"];
    neededForBoot = true;
  };
  fileSystems."/persist" = {
    device = "/state/persist";
    fsType = "none";
    options = ["bind"];
    neededForBoot = true;
  };

  fileSystems."/mnt/hdd".options = ["x-systemd.device-timeout=10s"];

  systemd.services.hdd-storage-prepare = {
    description = "Prepare the HDD Steam library";
    wantedBy = ["mnt-hdd.mount"];
    bindsTo = ["mnt-hdd.mount"];
    after = ["mnt-hdd.mount"];
    unitConfig.ConditionPathIsMountPoint = "/mnt/hdd";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      WorkingDirectory = "/mnt/hdd";
    };
    path = [pkgs.coreutils pkgs.util-linux];
    script = ''
      set -eu
      # Check the filesystem we will write to, not a hidden underlying mount.
      if [ "$(stat -c %d .)" != "$(stat -Lc %r ${lib.escapeShellArg config.fileSystems."/mnt/hdd".device})" ] ||
        [ "$(findmnt --noheadings --output FSTYPE --target .)" != ext4 ]; then
        echo "Refusing to prepare /mnt/hdd: the expected ext4 HDD is not mounted" >&2
        exit 1
      fi

      # Relative paths stay on this filesystem even if it is detached mid-run.
      test ! -L SteamLibrary
      chown max:users .
      chmod 0755 .
      install -d -m 0755 -o max -g users SteamLibrary
    '';
  };
}
