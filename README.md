# NixOS configuration

Personal NixOS hosts with explicitly composed system and Home Manager profiles.
No directory auto-discovery: adding a file does not enable or export it.

```text
flake.nix → hosts/default.nix → hosts/<host>/configuration.nix
                              ├── profiles/nixos/{workstation,gaming}.nix
                              ├── users/max/nixos.nix → users/max/home.nix
                              └── hosts/<host>/home.nix → profiles/home/*.nix

profiles → focused modules → native NixOS / Home Manager options
packages/ → local package recipes, independent of module policy
```

Host hardware, storage, displays and services belong in `hosts/`; identity and
personal state belong in `users/max/`. Profiles choose features; modules configure
one concern. See [the architecture audit](docs/ARCHITECTURE.md) for the comparison,
compatibility contract, file inventory and rollout precautions.

Desktop profiles select autostart applications; the autostart module owns only
session lifecycle. Normal app exits remain recorded until logout, and rebuilds
leave those launch units alone. Background services still use normal Home Manager
switching. Changes to existing autostart commands take effect at the next login.

External HTTP(S) links use the URL-privacy launcher. In Hyprland it focuses the
first existing Helium window before opening the cleaned URL, avoiding Chromium's
[last-focused popup/web-app regression](https://issues.chromium.org/issues/546631293).
Normal browser launches are unchanged; no profile data is rewritten. After
activating a Helium package update, fully quit and reopen Helium so new links do
not continue to use the old running binary.

Twitter/X links default to [Meowing Monster's Nitter fork](https://nitter.meowing.monster)
in both the external URL launcher and Helium's LibRedirect extension. The launcher
also redirects former TwitterViewer and old Nitter URLs. LibRedirect migrates its
former default instances on update but preserves custom choices; copied links
are still only cleaned, not redirected.

This is a convenience frontend, not an anonymity guarantee. The 2026-10-07 review
confirmed direct Twitter media requests by default, an open redirect in the
preferences endpoint, and no verified server-log retention guarantee. These
tradeoffs were explicitly accepted. Its [media-proxy preference](https://nitter.meowing.monster/settings)
can be enabled separately; this configuration does not set it. Bot protection
may require JavaScript. After activating the update, fully quit and reopen Helium
to load LibRedirect 3.4.0.5 and migrate the old selection.

Whiteforest uses the Hyprland portal's
[`screencopy.force_shm`](https://wiki.hypr.land/Hypr-Ecosystem/xdg-desktop-portal-hyprland/#configuration)
setting for screen sharing. Its Electron capture path fails to import DMA-BUF
frames (`EGL_BAD_MATCH`), leaving Vesktop without a video stream. Shared-memory
capture avoids that path but can cost more CPU at high resolutions; Ravenholm
retains the default DMA-BUF path. After rebuilding Whiteforest, fully quit Vesktop,
restart the portals with
`systemctl --user restart xdg-desktop-portal-hyprland.service xdg-desktop-portal.service`,
then reopen Vesktop. Restarting the portals ends any active screen shares.

## Whiteforest data drives

- `~/ProtonDrive`: a Home Manager-managed link to **`/mnt/ssd/ProtonDrive`**.
  These are ordinary files on the Crucial SATA SSD, available offline without
  rclone running. They are not placeholders or an evictable cache.
- `/mnt/ssd/proton-drive-sync`: persistent synchronization history and local
  recovery copies, outside the synchronized folder.
- `proton-drive-sync.timer`: two-way synchronization with `proton:` about
  15 minutes after the previous run finishes. File operations are immediate
  locally; cloud changes wait for a successful sync.
- `/mnt/hdd/SteamLibrary`: optional local Steam library on the Seagate HDD.
  The HDD root and library are writable by `max`; the existing default Steam
  library stays unchanged. Add this path in **Steam → Settings → Storage**, then
  select it for new installs or move individual games there.

Disk-dependent services refuse to prepare storage on missing/wrong mounts.
SSD directory preparation does not require authentication or a network.
Sync stops when the SSD mount disappears; the SSD root stays root-owned so a
missing disk cannot redirect user writes into tmpfs. Credentials live in
preserved `~/.config/rclone`, never in the Nix store. Local files and recovery
copies are not encrypted by rclone; Proton's cloud encryption does not encrypt
this SSD. The complete synchronized dataset and recovery copies must fit here.

### One-time HDD preparation

**Do not activate this HDD configuration before formatting its intended partition.**
The previous `/mnt/hdd` mount selected a full 16 MiB partition. The new mapping
selects the existing large partition by PARTUUID, which survives filesystem
formatting. No repartitioning or automatic formatting is configured.

The following is destructive and was authorized for the empty Seagate
ST2000DM008, serial `ZFL60ABG`, large ~1.8 TiB partition only. Confirm its identity
and that it is unmounted before proceeding. Never rerun the format after storing
games/data there; the SSD and NVMe are not targets.

```sh
lsblk -o NAME,MODEL,SERIAL,SIZE,FSTYPE,PARTUUID,MOUNTPOINTS
sudo mkfs.ext4 -L games -m 0 /dev/disk/by-partuuid/b9816d56-2d2c-4370-a6db-5796773dc219
```

After formatting succeeds, stop the **old small-partition mount** before
activation so it cannot remain mounted at the new HDD's path:

```sh
sudo systemctl stop mnt-hdd.mount
sudo nixos-rebuild switch --flake "path:$PWD#whiteforest"
findmnt /mnt/hdd
df -h /mnt/hdd
systemctl status hdd-storage-prepare.service
```

Run the rebuild from this repository. The expected result is an ext4 HDD of
about 1.8 TiB, with `/mnt/hdd/SteamLibrary` writable by `max`. The other small HDD
partitions are left untouched.

### Proton local-folder setup and authentication

Before activation, copy any existing `~/.config/rclone` contents to
`/persist/home/max/.config/rclone`, keeping ownership `max:users` and directory
mode `0700`. Do not hide existing credentials under an empty preservation bind
mount. Passwords, tokens and interactive 2FA remain runtime state; Nix declares
the package, paths, permissions, home link, services and timer.

If upgrading from the earlier FUSE setup, first finish pending uploads using the
old configuration, stop `proton-drive.service`, and verify `~/ProtonDrive` is
unmounted. Remove only the empty former mountpoint with `rmdir ~/ProtonDrive`
before activating the Home Manager link. If it is nonempty, preserve and inspect
its contents instead. Keep `/mnt/ssd/proton-drive/cache` until pending writes
have been recovered; do not copy sparse VFS-cache files as if they were complete
ordinary files. Neither activation nor this configuration deletes that cache.

After the HDD preparation above and activation, `~/ProtonDrive` already works
as a local SSD folder, even before Proton login:

```sh
readlink -f ~/ProtonDrive
df -h ~/ProtonDrive
```

To connect it to Proton, visit Proton Drive in the browser to initialize its
encryption keys. Run these commands as `max` (not `sudo rclone`):

```sh
rclone config
# Create remote "proton", type "protondrive"; enter credentials interactively.
# Supply a current TOTP code if required, and mailbox password for two-password accounts.
chmod 600 ~/.config/rclone/rclone.conf
rclone lsd proton:
rclone size proton:
```

The service expects a non-interactively readable config. Rclone's password
obscuring is not encryption at rest; protect this file and do not commit it.
Do not disable account 2FA or store its TOTP seed just to automate login.
Confirm the cloud files fit on the SSD, then initialize **once**:

```sh
sudo systemctl start proton-drive-sync-initialize.service
systemctl status proton-drive-sync-initialize.service
```

Initialization copies files in both directions without propagating deletions.
When the same name has different content on each side, the cloud version wins
and the previous local version is saved under
`/mnt/ssd/proton-drive-sync/backups/`. Successful initialization enables the
normal timer-driven workflow; before credentials and initialization exist,
scheduled sync skips. The hidden `.proton-drive-sync-check` file must remain
on both sides: it detects missing or inaccessible trees.

Normal sync propagates **edits, renames and deletions in both directions**.
Simultaneous edits retain both versions as numbered conflict files. Cloud-side
deletions/overwrites save the old local file in the recovery directory; local
deletions propagate to Proton, so synchronization is not an independent backup.
Recovery copies are not automatically pruned. A run deleting more than 25% of
the files on either side aborts for manual review, including large folder moves.
Size and checksums are compared because Proton cannot preserve arbitrary
modification times; hashing the local tree can take time for large datasets.

```sh
sudo systemctl start proton-drive-sync.service  # Optional: sync immediately.
systemctl list-timers proton-drive-sync.timer
journalctl -u proton-drive-sync.service -n 50 --no-pager
```

Do not delete sync history or blindly rerun `bisync --resync` after errors.
The configuration never automatically reinitializes: review both trees and
recovery copies first. Expired sessions may require interactive authentication;
interrupted Proton uploads can leave drafts that need manual resolution.
The [Proton backend remains experimental](https://rclone.org/protondrive/), and
[bisync documents its safety rules and backend limitations](https://rclone.org/bisync/).
Local-folder access does not depend on either service succeeding.

## Reuse on a work MacBook

The explicit [Home Manager exports](modules/home/exports.nix) are `neovim`,
`ideavim`, `git`, `git-hooks`, `fish` and `zellij`. Each is opt-in, without
personal identity or Linux desktop configuration. Existing editor shortcuts are
shared unchanged; no Command-key substitutions are introduced.

Use selected modules in standalone Home Manager or a future nix-darwin host.
The [source-only work-flake example](docs/ARCHITECTURE.md#work-macbook-reuse)
avoids evaluating this personal flake's local RSS proxy input. Darwin module
evaluation is tested; a Mac build and physical keyboard test are still required.

## Verification

```sh
nix fmt
nix flake check --no-build --no-write-lock-file
nix flake check --no-write-lock-file
nix build .#nixosConfigurations.whiteforest.config.system.build.toplevel --dry-run
nix build .#nixosConfigurations.ravenholm.config.system.build.toplevel --dry-run
```

For an unstaged checkout, use `path:$PWD` instead of `.` so Nix includes new files.
This flake deliberately retains its local `rss-archive-proxy` input; building the
personal hosts requires that checkout.

**Before activating Whiteforest:** preserve existing qBittorrent mutable state as
described in [rollout](docs/ARCHITECTURE.md#rollout-and-rollback). No activation,
password migration or reboot is part of the architecture refactor.

[Git hook behavior and installation](docs/GIT_HOOKS.md).
