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

  # Keep the existing network identity, not NetworkManager's mutable policy.
  preservation.preserveAt."/persist".files = [
    {
      file = "/var/lib/NetworkManager/secret_key";
      how = "symlink";
      configureParent = true;
    }
  ];
  systemd.services.NetworkManager = {
    unitConfig.RequiresMountsFor = "/persist";
    path = [pkgs.coreutils];
    preStart = ''
      key=/persist/var/lib/NetworkManager/secret_key
      if ! test -e "$key"; then
        # NetworkManager atomically replaces a missing/invalid key, which would
        # replace the symlink on tmpfs. Bootstrap the documented v2 seed format.
        umask 077
        tmp=$(mktemp "$key.XXXXXXXX")
        trap 'rm -f -- "$tmp"' EXIT
        (printf '%s' nm-v2:; head -c 32 /dev/urandom | base64 -w0) > "$tmp"
        mv -- "$tmp" "$key"
      fi
    '';
  };

  # Stage 2 sees /state without x-initrd.mount in the live mount options.
  # Stopping it at umount.target also stops /nix while PID 1 uses the store.
  # Leave /state and its /nix bind for the shutdown ramfs instead.
  systemd.mounts = [
    {
      what = config.fileSystems."/state".device;
      where = "/state";
      overrideStrategy = "asDropin";
      unitConfig.DefaultDependencies = false;
    }
  ];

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
