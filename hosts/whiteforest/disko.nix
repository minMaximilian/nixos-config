# Offline replacement only. Never import into the running host (see docs/DISKO.md).
{
  disk,
  rootMountPoint ? "/mnt",
  ...
}:
assert builtins.match "/dev/disk/by-id/[a-zA-Z0-9][a-zA-Z0-9._:+-]*" disk
!= null
&& builtins.match ".*-part[0-9]+" disk == null;
assert rootMountPoint == "/mnt"; {
  disko.devices = {
    disk.system = {
      type = "disk";
      device = disk;
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            priority = 1;
            device = "${disk}-part1";
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              extraArgs = ["-F" "32" "-i" "77918E92"];
              mountpoint = "/boot";
              mountOptions = ["fmask=0077" "dmask=0077"];
            };
          };
          state = {
            device = "${disk}-part2";
            size = "100%";
            content = {
              type = "filesystem";
              format = "ext4";
              extraArgs = ["-U" "b41e5b4b-5020-4c15-bd40-0f78d2c8e237"];
              mountpoint = "/state";
              # Disko mounts alphabetically: nodev binds would precede /state.
              postMountHook = ''
                mkdir -p /mnt/state/nix /mnt/state/persist /mnt/nix /mnt/persist
                mount --bind /mnt/state/nix /mnt/nix
                mount --bind /mnt/state/persist /mnt/persist
              '';
            };
          };
        };
      };
    };
    nodev."/" = {
      fsType = "tmpfs";
      device = "none";
      mountOptions = ["defaults" "size=8G" "mode=755"];
    };
  };
}
