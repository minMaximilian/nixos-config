# NixOS configuration

Personal NixOS configuration with explicitly composed NixOS and Home Manager
profiles. Adding a file does not enable or export it.

| Host | Role |
| --- | --- |
| [`whiteforest`](hosts/whiteforest/) | Workstation and gaming host with a tmpfs root, Preservation, local storage and feed services, and on-demand Proton VPN |
| [`ravenholm`](hosts/ravenholm/) | Workstation and gaming host; does not use Whiteforest's persistence policy |

See [Architecture and rollout](docs/ARCHITECTURE.md) for ownership, desktop
workarounds, and state that must be migrated before switching. See
[Git hook behavior and installation](docs/GIT_HOOKS.md) for per-repository setup.

## Whiteforest recovery and auditing

- Run `nix run .#audit-persistence` as your normal user before reboot to see
  files outside home mounts, grouped by directory. Add `-- --include-cache`
  for caches. Symlinks and mounted trees are skipped. Review candidates;
  generated files and logs can also appear. A partial scan exits nonzero.
- [Offline replacement disk plan](docs/DISKO.md) (separate from host activation).
- [Encrypted credential recovery](docs/CREDENTIALS.md) with post-quantum age.

## System updates

Build without activating first (see [Verification](#verification)). Update
the lock only when intentional, then review it:

```sh
nix flake update
```

Read the [rollout and rollback checklist](docs/ARCHITECTURE.md#rollout-and-rollback)
before a switch. On Whiteforest, [provision the Miniflux environment file](docs/ARCHITECTURE.md#whiteforest-credentials)
before switching and prepare any state moves while the
old files are still visible, and check the [HDD warning](#one-time-hdd-preparation)
if its large partition has not yet been prepared. Activate only the host
that you are on:

```sh
sudo nixos-rebuild switch --flake .#whiteforest
```

For Ravenholm instead:

```sh
sudo nixos-rebuild switch --flake .#ravenholm
```

`nix profile list` can identify imperative copies that shadow declarative
packages. If an older REA, Reolink, Statlocker or `claude-code-nix` profile entry
still exists, remove it only after verifying its replacement is active.

## Desktop

Both hosts use Hyprland under UWSM with [XWayland](https://wiki.hypr.land/configuring/extra/xwayland/)
for legacy X11 clients. Neither host enables standalone Xorg or selects
`xterm`. The desktop uses Nixpkgs' [Krita 6](https://krita.org/en/release-notes/krita-5-3-release-notes/),
the Qt 6 release with native Wayland support. After switching, manually check
that a legacy X11 client opens through XWayland. In Krita, test tablet input
(including pressure) and open, save and reopen a copy of a representative
`.kra` file.

Autostart commands take effect at the next login. To pick up a package update
earlier, fully quit and reopen the running app. For Vesktop, that includes
tray processes and any old Discord client; launch `vesktop`, not `discord`.
For Helium, a full restart also loads the updated LibRedirect extension.

External HTTP(S) links are cleaned and opened in Helium. Twitter/X links
default to [mizuki::nitter](https://ruf.st) in both the launcher and LibRedirect;
the launcher also handles former TwitterViewer and Nitter URLs. LibRedirect
migrates old defaults but preserves custom choices. Copied links are cleaned,
not redirected. The instance is a convenience frontend, not an anonymity
guarantee: media links can go directly to Twitter, server-log retention is
unverified, and its [preferences](https://ruf.st/settings) are not managed here.

Both workstations use Bootvine for boot and shutdown status. Press `q`, `Esc`
or `Ctrl-C` to return to systemd status lines unless a passphrase prompt is open.

## Terminal shortcuts

Hyprland's `Super+Q` opens Ghostty in a UWSM app scope and attaches to or creates
a Zellij session. Zellij leaves `Ctrl+O` unbound so Neovim receives its jump-list
shortcut. See [Zellij's shortcut collision guide](https://zellij.dev/tutorials/colliding-keybindings/).
The desktop retains Stylix's generated Zellij theme, including in simplified
UI; Ghostty supplies the ANSI colors inside panes. Closing a window detaches
from the session. Shutdown preserves serialized layouts for resurrection,
not running processes; see [state migration](docs/ARCHITECTURE.md#whiteforest-persistence-rollout)
before enabling the Zellij mounts.

## Whiteforest Proton VPN

This is [Proton's manual Linux WireGuard workflow](https://protonvpn.com/support/wireguard-linux/#wg-quick)
using NixOS's `wg-quick` service. Sign in to your [Proton account](https://account.protonvpn.com/),
choose **Downloads → WireGuard configuration**, select **Linux** and a server,
then [generate and download a fresh `.conf`](https://protonvpn.com/support/wireguard-configurations/).
Use a fresh profile rather than an older one that may lack IPv6 support.

On Whiteforest, with `/persist` mounted, install the downloaded file as root:

```sh
sudo install -d -m 0700 /persist/etc/wireguard
sudo install -m 0600 /path/to/download.conf /persist/etc/wireguard/protonvpn.conf
```

The profile contains your private key. Keep it, including any remaining
downloaded copy, private; never put it in the repository or the Nix store.
After activating the configuration, start the tunnel on demand:

```sh
sudo systemctl start wg-quick-protonvpn
sudo wg show protonvpn
resolvectl status protonvpn
```

Generate traffic and confirm a recent handshake and transfer in `wg show`,
and check that `resolvectl` shows the profile's DNS on the tunnel. Use
[Proton's public IP checker](https://protonvpn.com/what-is-my-ip-address),
[its linked IPv6 test](https://test-ipv6.com/) and
[its DNS leak check instructions](https://protonvpn.com/support/dns-leaks-privacy/#how-to-check-for-dns-leaks)
to verify the tunnel egress and that your regular public IP or ISP DNS is not
exposed. For these checks, use the system resolver rather than a browser's
custom DNS provider.

```sh
sudo systemctl stop wg-quick-protonvpn
```

The tunnel is **on demand only** and does not start at boot. There is **no Proton
app kill switch**: traffic uses the normal network outside the tunnel when the
service is stopped. The firewall uses NixOS's default `loose` reverse-path
filter; it is not disabled for Proton VPN. These are deployment checks, not a
report of live VPN connectivity.

Proton Drive below is a separate service and does not require this VPN.

## Verification

Use the existing lock and build both host closures before switching when
changing shared configuration:

```sh
nix fmt
nix flake check --no-build --no-write-lock-file
nix flake check --no-write-lock-file
nix build .#nixosConfigurations.whiteforest.config.system.build.toplevel --no-write-lock-file
nix build .#nixosConfigurations.ravenholm.config.system.build.toplevel --no-write-lock-file
```

Add `--dry-run` to see a build plan without building. Git-backed `.` reads
the working tree for tracked files. Add new sources to Git before checking.
For untracked files, `nix flake check "path:$PWD" --no-build --no-write-lock-file`
also includes ignored files; use it only in a clean source directory.
The [RSS archive proxy](packages/rss-archive-proxy) builds from this checkout.
The no-build
check evaluates configurations and checks; it does not execute the fixtures
or exercise login, UI, networking or persistence across a reboot.

## Reuse on a work MacBook

The six opt-in [Home Manager exports](modules/home/exports.nix) are `neovim`,
`ideavim`, `git`, `git-hooks`, `fish` and `zellij`. The
[source-only work-flake example](docs/ARCHITECTURE.md#work-macbook-reuse)
avoids evaluating unrelated root flake inputs. A real Mac
build and physical keyboard check are separate from module evaluation.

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
sudo nixos-rebuild switch --flake .#whiteforest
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
