# Whiteforest: offline system disk replacement

[`disko.nix`](../hosts/whiteforest/disko.nix) is a standalone Disko v1.13.0
recipe for **one blank replacement disk**. Never import it into NixOS or run it
on the installed machine. The live configuration remains in `storage.nix` and
`hardware-configuration.nix`. Neither secondary drive is part of this recipe.

## Review without executing

From the repository root, as an ordinary user:

```sh
nix run .#disko -- --dry-run --mode format,mount \
  --argstr disk /dev/disk/by-id/TEST-ONLY hosts/whiteforest/disko.nix
```

Read the printed script with `less`; **do not execute it**. `--dry-run` builds
the script without checking any hardware. The required `disk` argument accepts
a whole-disk by-id path, rejects `-partN` aliases and has no default. This
checks spelling only: a secondary disk can also have a valid by-id name.

## Replacement plan

1. Verify a separate, consistent backup of all of `/state`, including `nix`
   and `persist`, with databases stopped or properly backed up. Prepare a UEFI
   NixOS installer, this checkout, and any closures needed
   without network access. Keep recovery material off the replacement.
2. Power down and physically disconnect the original system disk **and both
   secondary drives**. The replacement deliberately duplicates the original
   filesystem UUIDs. Never present both system disks to the same boot or
   recovery environment. Keep the original offline for rollback.
3. Boot the installer. Compare the replacement's physical serial, model and
   capacity with `lsblk` and the resolved by-id link. Confirm it is blank,
   unused, distinct from installer and backup media, and `/mnt` has no mounts
   or contents. Repeat the dry run with its actual by-id path. Check that all
   partition operations use that disk and its `-part1` and `-part2` aliases.
4. Only after verification, the privileged installation step is the reviewed
   `format,mount` invocation without `--dry-run`. **This writes the disk.**
   Stop on existing signatures or unexpected mounts; Disko can skip existing
   filesystems. Do not retry over mounted binds or use this as a migration tool.
5. Verify the GPT, filesystem IDs and `findmnt -R /mnt` before restoring:

   | Installer path | Expected backing |
   | --- | --- |
   | `/mnt` | tmpfs, limit 8 GiB, mode 0755 |
   | `/mnt/boot` | partition 1, 1 GiB EFI FAT32, `7791-8E92` |
   | `/mnt/state` | partition 2, remaining space, ext4 `b41e5b4b-5020-4c15-bd40-0f78d2c8e237` |
   | `/mnt/nix`, `/mnt/persist` | binds from `/mnt/state/nix`, `/mnt/state/persist` |

   The mount root is fixed at `/mnt`. A post-mount hook creates the binds
   after ext4 mounts because Disko otherwise sorts mountpoints alphabetically.
6. Restore the contents of `/state` into `/mnt/state`, keeping the mounted
   `nix` and `persist` directories in place. Preserve numeric ownership,
   permissions, ACLs, extended attributes, hard links and symlinks. Restore
   the Nix store and database together, or populate `/mnt/nix` with a fresh
   NixOS installation. **Restore `/persist` before installation or activation**:
   check `etc/passwords/{max,root}`, `etc/machine-id`, NetworkManager identity,
   WireGuard and Miniflux secrets, PostgreSQL, RSS histories and user data.
   See [state and migration notes](ARCHITECTURE.md). Empty binds provide none
   of this state.
7. Install the Whiteforest configuration and systemd-boot from the installer
   (e.g. `nixos-install --root /mnt --flake .#whiteforest --no-root-passwd`
   with restored password hashes). Verify the EFI files and boot entry before
   shutdown. Disko alone installs no OS or bootloader. Reconnect only the
   secondary drives while powered off; leave the old system disk disconnected.
