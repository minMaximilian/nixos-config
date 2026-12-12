# Architecture and operations

This flake uses native NixOS and Home Manager modules with explicit imports.
`whiteforest` and `ravenholm` are the two workstation/gaming configurations.
The NixOS base profile has no desktop dependency and can compose with the
personal user for headless use.

For commands, see the [README](../README.md#system-updates). Before deployment,
read [Rollout and rollback](#rollout-and-rollback).

## Ownership and dependency direction

```text
flake.nix (native nixosSystem constructor)
└── nixosConfigurations.<host>
    └── hosts/<host>/configuration.nix
        ├── hardware, storage and host services
        ├── profiles/nixos/{base,workstation,gaming}.nix → system modules
        ├── users/max/nixos.nix → users/max/home.nix (identity and personal base)
        └── hosts/<host>/home.nix → profiles/home/*.nix → Home Manager modules
```

| Location | Owns |
| --- | --- |
| [`flake.nix`](../flake.nix), [`shells.nix`](../shells.nix) | Inputs, native host construction, outputs, dev shells and formatter |
| [`hosts/`](../hosts/) | Constructor, machine hardware/storage, displays, gamescope dimensions, and host-only services |
| [`users/max/`](../users/max/) | Account, groups, password policy, Git/SSH identity, sole Home Manager integration, and personal persistence |
| [`profiles/`](../profiles/) | Feature composition and package-only selections; development explicitly includes its base |
| [`modules/nixos/`](../modules/nixos/), [`modules/home/`](../modules/home/) | Focused features in their own context; system modules do not write a user's desktop settings |
| [`modules/shared/theme.nix`](../modules/shared/theme.nix) | Plain theme values imported by system and user features |
| [`packages/`](../packages/) | Recipes and payloads, independent of host/user policy; e.g. the URL-privacy launcher and qBittorrent search-plugin sources |
| [`lib/`](../lib/) | Pure helpers; the Minecraft library list is shared, but callers own their JDK, udev, and environment selections |
| [`tests/`](../tests/) | Regression fixtures and concrete configuration snapshots |

Import a private feature to select it. Use native options and `callPackage`
before adding wrappers. The system base constructs `localPackages` once and
passes it through the user integration to Home Manager. It is not a public overlay
or a dependency of portable modules. There is no directory discovery, global
`vars` bridge, import-all root, or public NixOS module/profile collection.

Whiteforest also builds the separate `../pihole` Raspberry Pi appliance flake
using `aarch64-linux` binfmt emulation and the nixos-raspberrypi cache. Ravenholm's
Noctalia DP-3 override and workspace rules share [the dual-monitor layout](../hosts/dual-monitor.nix)
with Whiteforest. Each host selects its own gamescope dimensions.

## Desktop and service behavior

- **Hyprland and portals:** Home Manager renders `~/.config/hypr/hyprland.lua`
  (`configType = "lua"`). Hosts supply `hl.monitor` tables via
  `wayland.windowManager.hyprland.settings.monitor` and append workspace rules. Use
  [Lua configuration](https://hypr.land/news/26_lua) and Lua dispatcher
  expressions such as `hyprctl dispatch 'hl.dsp.focus({ workspace = 3 })'`.
  Validate generated settings with `Hyprland --verify-config -c <file>`; the
  pinned package ships API stubs in `share/hypr/stubs/hl.meta.lua`. The Hyprland
  portal requires `graphical-session.target` so late D-Bus activation cannot
  restart it after logout when UWSM has not cleared `WAYLAND_DISPLAY`.
- **Whiteforest display and capture:** XDPH uses `screencopy.force_shm` because
  DMA-BUF import failed in Vesktop (`EGL_BAD_MATCH`); Ravenholm keeps DMA-BUF.
  While XDPH is 1.5.0, Whiteforest uses the stable Qt picker to avoid the
  [Hyprtoolkit picker's teardown crash](https://github.com/hyprwm/xdg-desktop-portal-hyprland/pull/432).
  It offers monitor, window and region selection, not the workspace tab.
  `render.cm_auto_hdr` is off to keep fullscreen video on the existing 8-bit
  sRGB outputs and avoid gamut warnings; colour management remains enabled.
- **Noctalia and Stylix:** Use Home Manager's native `programs.noctalia` with
  the pinned flake package; importing Noctalia's upstream module too duplicates
  options. The flake follows the system Nixpkgs so the shell's glibc can load the
  system Mesa EGL vendor. Noctalia alone owns the wallpaper; the desktop profile
  disables Stylix's Hyprpaper integration and target. The [GTK4 accent workaround](https://github.com/nix-community/stylix/issues/2472)
  only applies to `adw-gtk3` 6.5, whose stylesheet bypasses Stylix's accent.
- **Autostart:** The [autostart module](../modules/home/gui/autostart/) owns the app list and
  session lifecycle: successful exits remain recorded until logout and
  `X-SwitchMethod = "keep-old"` leaves changed launch units alone on switch.
  Background services switch normally. Home Manager configures Vesktop and its
  Vencord plugins via Nixcord, so read-only plugin settings are expected.
  Vesktop's main process gets time to exit before its helpers stop, avoiding
  [Chromium #580525223](https://issues.chromium.org/issues/580525223) without
  disabling acceleration. Do not delete any old official Discord profile as
  part of the switch; it is no longer selected for preservation.
- **Browser links:** The URL-privacy launcher focuses the first existing Helium
  window under Hyprland before opening a cleaned external link. This avoids
  Chromium's [last-focused popup/web-app regression](https://issues.chromium.org/issues/546631293).
  Normal browser launches are unaffected; browser state is not rewritten.
- **Ghostty and Zellij:** The user manager closes local Zellij sessions before
  stopping Ghostty's surface scopes, letting Zellij serialize their layouts.
  The 10-second stop timeout is for those scopes (including any other commands
  inside them), not all user units. The desktop pins the Stylix-generated theme
  to avoid Zellij's bundled light palette; simplified UI uses contrasting theme
  colours for hovered and alternating tabs.
- **Bootvine:** The workstation profile uses native `services.bootvine` and
  retains its CLI. It displays the systemd job tree during initrd, stage 2 and
  shutdown. It needs no persisted state. NixOS uses systemd initrd without the
  former `boot.initrd.systemd.enable` option.
- **Audio:** Volume shortcuts use WirePlumber's `wpctl`; no `pw-volume` package
  is needed.

## Package maintenance

- **Codex:** The [official binary](../packages/codex/default.nix)
  is a fallback only while the pinned Nixpkgs package is older.
- **OpenCode:** The [package update](../packages/opencode/default.nix)
  is applied locally only until the pinned Nixpkgs package catches up. The
  development profile disables [session tabs](https://opencode.ai/docs/cli/config#tabs)
  through Home Manager's `programs.opencode.cli`; `mutableSettings` keeps the user's `cli.json` writable.
  The legacy [Stylix target](https://github.com/nix-community/stylix/pull/2268)
  stays disabled until it writes OpenCode 2 settings and themes.
- **Sonora:** The [upstream stable flake](https://github.com/sonorahq/sonora#nix)
  keeps its own Nixpkgs pin to use Sonora's signed Cachix cache. Autostart runs it
  directly and Hyprland places it on workspace 4.
- **Reolink:** [`packages/reolink`](../packages/reolink/) wraps the official
  Windows Client in Nixpkgs Wine staging; Linux is
  [not officially supported](https://support.reolink.com/articles/360012466173-Introduction-to-Reolink-Client-Versions/).
  Staging avoids the renderer crash seen with Wine 11.0. The launcher uses
  `--disable-gpu` to avoid a blank Add Device dialog; it does not disable the
  sandbox. The file-backed log at `$XDG_CACHE_HOME/reolink/client.log`
  (normally `~/.cache/reolink/client.log`) avoids a Wine/Electron
  `uv_pipe_open` startup error. Update the vendor installer version, URL and
  hash together; the Windows self-updater cannot write to the Nix store.
- **Statlocker:** Update the AppImage version and hash in
  [`packages/statlocker-companion`](../packages/statlocker-companion/) from the
  [vendor manifest](https://updates.statlocker.gg/companion/latest.json).
  The FHS wrapper supplies `libgpg-error`. The launcher seeds the generated
  recorder into a writable `gsr` runtime so upstream can write its fingerprint
  and update it; replacing the recorder does not replace matches, clips or
  preferences. Home Manager owns the `statlocker-desktop` callback handler so
  launch goes through the wrapper. GNOME Keyring stores login tokens; login
  and unlock still require user interaction. Wayland capture is unvalidated
  upstream; no privileged KMS setup, added capabilities or `ptrace_scope`
  changes are configured.
- **REA:** [`packages/rea`](../packages/rea/) pins the npm dependency graph and
  the nested Frida native binding. Update the manifest, lockfile, dependency
  hash and binding together. The recipe reads the exact `rea-agents` version
  from the manifest and uses Nixpkgs' Node 24.
- **ZLS:** Update the ZLS source, nested `zig-flake` and Zig overlay together
  when required to supply the compiler selected by upstream.

The stable Nixpkgs input supplies Jujutsu and Whiteforest's version-gated
screen-share picker. LibreOffice, Deadlock Mod Manager and Krita use the
locked unstable packages. For temporary workarounds, retain the reason, upstream
link and retirement condition; see [AGENTS.md](../AGENTS.md).

## Work MacBook reuse

Home Manager supports both standalone Darwin and nix-darwin integration.
An actual Mac host can use either; no nix-darwin input or dummy host is needed
before that machine exists.
[Home Manager installation modes](https://nix-community.github.io/home-manager/installation.html).

| Export | Required extra input when enabled | Scope |
| --- | --- | --- |
| `neovim` | `inputs.nixCats` | Shared editor/LSP/plugins; debug and Godot default off |
| `ideavim` | None | Shared .ideavimrc, independent of installing IntelliJ |
| `git` | None | Git behavior, no personal identity and no automatic hooks |
| `git-hooks` | None | Formatting templates/tools; Fish helpers only when Fish is enabled |
| `fish` | None | Shell configuration |
| `zellij` | None | Multiplexer configuration and bindings |

All six `myOptions.<name>.enable` switches default to false.
Optional Neovim nightly/ZLS inputs and Stylix integration remain optional.
The manifest is also published as `homeModules`. These exports do not depend
on personal identity, SSH hosts, Linux desktop modules, `self` or `localPackages`.
Personal base/development/desktop profiles are **not** portable exports.

For a separate work flake, import this repository as source. A
[`flake = false` input](https://nix.dev/manual/nix/2.34/command-ref/new-cli/nix3-flake.html)
avoids evaluating this personal root flake and its unrelated inputs:

```nix
{
  inputs = {
    personal = {
      url = "github:minMaximilian/nixos-config";
      flake = false;
    };
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nixCats.url = "github:BirdeeHub/nixCats-nvim";
  };

  outputs = { personal, nixpkgs, home-manager, nixCats, ... }: let
    shared = import (personal + "/modules/home/exports.nix");
  in {
    homeConfigurations.work = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs { system = "aarch64-darwin"; };
      extraSpecialArgs.inputs = { inherit nixCats; };
      modules = [
        shared.neovim
        shared.ideavim
        shared.git
        shared.fish
        shared.zellij
        {
          home.username = "work";
          home.homeDirectory = "/Users/work";
          home.stateVersion = "25.11"; # Choose once for the new home; do not bump casually.
          myOptions = {
            neovim.enable = true;
            ideavim.enable = true;
            git.enable = true;
            fish.enable = true;
            zellij.enable = true;
          };
          programs.git.settings.user = {
            name = "Work Name";
            email = "work@example.com";
          };
        }
      ];
    };
  };
}
```

Commit the work flake's lockfile and pin a source revision. A Mac configuration
composed here in the future can also import the manifest directly and supply
its own identity. Keep shared PC-style editor bindings unchanged; validate the
physical keyboard, terminal Option/Alt behavior, clipboard and IDE plugin
before adding any Mac-specific remapping.

## Miniflux feed sources

Whiteforest's Business Post proxy uses the publisher's
[`/rss-feed/all/`](https://www.businesspost.ie/rss-feed/all/) endpoint because
the legacy `/feed/` returns HTML. The local subscription and separate cache are
independent of the publisher URL. The [proxy source and tests](../packages/rss-archive-proxy/)
are part of this repository. Update `vendorHash` when Go dependencies change.
Verify and refresh an existing YouTube feed before
replacing channel IDs on 404/500 responses, which can be transient.
`POLLING_PARSING_ERROR_LIMIT=0` keeps failed feeds in the polling schedule.
The proxy skips repeated nonempty GUIDs during archiving and emits only the
newest copy per GUID before applying its 200-item limit. This does not change
existing Miniflux entries or remove cached history.

## Whiteforest credentials

Before switching, provision `/persist/etc/miniflux/admin.env` on the mounted
`/persist` filesystem. Use a root-owned directory (0700) and regular file
(root, 0600). Both Miniflux and the feed synchronizer read this systemd
`EnvironmentFile` at runtime. Set `ADMIN_USERNAME` and `ADMIN_PASSWORD` to
the **existing** account values, one assignment per line, outside the checkout.
The switch checks file presence, owner and mode. Changing the environment
file alone does not reset an existing database password. Previous revisions
and store generations still contain the old password; rotate it separately.

For a first deployment from a persistent root, prepare the login hashes before
enabling `users/max/passwords.nix`. With `/persist` mounted and the original
shadow database still active, run `sudo ./scripts/migrate-shadow-to-passwords.sh`
once. It refuses to overwrite existing files and requires a usable `max` entry;
an intentionally locked `root` is skipped. Confirm `/persist/etc/passwords/max`
is nonempty, root-owned and mode 0600 without printing its contents. On an
existing Whiteforest installation retain the current password files.

## Rollout and rollback

1. Review changes and use the [verification commands](../README.md#verification)
   to evaluate checks, run the fixtures and build before switching.
2. On Whiteforest, [prepare runtime credentials](#whiteforest-credentials) and
   follow the data migration below before the first activation
   that mounts each new path. Do not reboot before copying live tmpfs state.
   Read [HDD preparation](../README.md#one-time-hdd-preparation) if needed.
   Review the per-application upgrade notes, including Prism Java paths, on
   both hosts. Finish any active Oh My Pi sessions and background jobs before
   switching to the generation that removes it.
3. [Switch explicitly](../README.md#system-updates), then confirm login,
   displays, audio, editor, Git hooks, feeds and application state. Check
   capture and drawing with real devices if affected. A reboot is a separate
   check for tmpfs-root persistence; a successful build does not test this.
4. Keep a previous boot generation and state backups. Use that generation or
   build the known-good revision in a separate checkout; do not reset a dirty
   worktree or delete newly persisted data. Rolling back Nix does not undo
   runtime state migrations.

### Whiteforest persistence rollout

Whiteforest has an 8 GiB tmpfs root. Host storage owns `/state`, `/nix` and
`/persist`; the Preservation module owns generic system state and machine ID.
The `/state` mount drop-in leaves `/state` and dependent `/nix` mounts for the
final shutdown ramfs so `umount.target` cannot pull `/nix/store` out from under
systemd. Initrd mounts, store protections and ordinary `/persist` bind shutdown
are unchanged. See [`storage.nix`](../hosts/whiteforest/storage.nix) and
[Preservation's options](https://nix-community.github.io/preservation/configuration-options.html).

Before a new user bind mount, close the app and inspect the live path and the
matching destination under `/persist/home/max`. If there is mutable data and
the destination is absent, create its parent and copy the directory preserving
owner, mode and symlinks. If both exist, back up and compare them before
merging; never overwrite blindly. Verify contents and ownership before
activating. Match private directory modes in
[`users/max/persistence.nix`](../users/max/persistence.nix). Do not restore
retired app trees or regenerable caches; do not discard a mixed-state directory
merely because some children are declarative.

| State | Live path and first-mount precaution |
| --- | --- |
| **qBittorrent** | Copy `~/.config/qBittorrent` and `~/.local/share/qBittorrent` with qBittorrent stopped. Keep `BT_backup`, categories, RSS, and resume SQLite files and sidecars together. Do not dereference Nix-managed links. Home Manager regenerates `qBittorrent.conf`, `qBittorrent-data.conf` and search-plugin links; GUI changes to those two `.conf` files do not survive activation. See [qBittorrent's state locations](https://github.com/qbittorrent/qBittorrent/wiki/Frequently-Asked-Questions). |
| **Claude Code** | Close Claude and ensure `/persist/home/max/.claude/.claude.json` contains the current global state; preserve the former single-file backing copy for rollback. The directory mount allows atomic replacements. If moving the token out of user JSON, provision `~/.claude/zai-token` with mode `0600` as described below. |
| **Codex** | Keep `~/.codex` writable and preserve existing auth, trust, history, databases and sessions. |
| **OpenCode** | Close OpenCode and stop its background service (`opencode service stop`, if it is running) before copying any live `~/.config/opencode`, `~/.local/share/opencode`, or `~/.local/state/opencode` data. Keep the existing persisted config, credentials and session database. Back up v1 data before the first v2 launch; see the [v2 migration guide](https://opencode.ai/docs/migrate-v1), especially its plugin compatibility notes. |
| **Ghidra** | Close Ghidra and copy any existing `~/.config/ghidra` before the first mount. For GUI projects on Whiteforest, choose a directory on persistent storage, such as a `projects` subdirectory of `~/.config/ghidra`. |
| **Zellij** | Preserve serialized layouts in `~/.cache/zellij` and setup choices including wizard dismissal in `~/.local/share/zellij`. Compare any existing destinations before merging. |
| **Unity saves** | Exit both games and verify the live save data is copied to the matching persisted paths under `~/.config/unity3d`: `IronOak Games/FTK/save` and `PlayStack/The Case of the Golden Idol`. These saves are outside the Steam library. |
| **JetBrains** | Close IntelliJ and copy `~/.cache/JetBrains/IntelliJIdea<major.minor>/LocalHistory` to its version-matched path under `/persist/home/max`; do not restore other IDE caches or merge history across versions. Keep settings, plugins and `~/.java/.userPrefs` (EULA and license state) writable. |
| **Sonora** | Quit Sonora and the old TIDAL launcher. Copy `~/.config/sonora` and `~/.local/share/sonora` if present. Keep old TIDAL Chrome data in `/persist/home/max/.config/tidal` for rollback; Sonora needs separate TIDAL authorization in a browser. |
| **Deadlock Mod Manager** | Close the app and copy `~/.local/share/dev.stormix.deadlock-mod-manager` (auth, mods, profiles and databases) and `~/.config/dev.stormix.deadlock-mod-manager` (preferences) if present. The Nixpkgs WebKitGTK build has the same state paths; caches are not preserved. |
| **Reolink** | Close the client and copy `~/.local/share/reolink` if present. Its private `$XDG_DATA_HOME/reolink/wine` prefix holds saved devices, credentials and preferences. |
| **Statlocker** | Close the app and copy `~/.local/share/statlocker-companion` and `~/.local/share/com.statlocker.companion` if present; keep the existing keyring for login state. |
| **REA** | Close REA and copy existing `~/.rea` before mounting it. Read release requirements below before relying on existing captures and settings. |
| **BedrockOnLinux** | Exit the game and launcher, then copy existing `~/.local/share/bedrock-on-linux` and `~/.config/bedrock-on-linux` privately. This includes worlds, the Wine prefix, engines/game versions, settings and Microsoft tokens. Keep the default data path unless its replacement is also persisted. |

Claude's provider policy and Codex's approval/sandbox requirements are
generated under `/etc`. Keep runtime credentials out of Nix. For Claude, the
helper reads `zai-token` first and falls back to the token in old user settings
if the file is absent. Before the first bind mount, make sure a new token file
is also in the persisted `.claude` directory. Verify it works before removing
the old token. Codex's model availability depends on the account.

On Whiteforest, the removal leaves `/persist/home/max/.omp` intact for rollback
but no longer bind-mounts it at `~/.omp`.

Whiteforest's wired NetworkManager profile is declarative; only its random
host key is carried forward from `/var/lib/NetworkManager`. Permanent profiles
belong in Nix and their secrets in a runtime environment file. Finish pending
print jobs before switching to stateless CUPS: it does not retain the spool,
and queues belong in `hardware.printers.ensurePrinters`. Locked GNOME keys
come from system dconf; other GUI changes can last only until reboot. Only
Whiteforest starts Solaar and seeds its model-only preferences into a writable
file on a fresh home; runtime device identifiers do not belong in Nix.
Activation replaces an empty, unwritable mountpoint left by retiring the Solaar
bind mount. It does not remove nonempty directories or overwrite existing settings.
Keep old dconf and Solaar backing data for rollback without remounting it.
The persistent journal is capped at 1 GiB and 30 days, and external coredumps
have a 1 GiB budget. Whiteforest provides `trafilatura` through Nix instead of
persisting an imperative uv installation.

### RSS histories, last login and timer stamps

On the first Whiteforest rollout of these mounts, stop both proxies and copy
the live history, last-login database and persistent timer stamps before
switching. Use the current login session without an intervening login or
scheduled run. The switch checks the history copies against the live files;
do not reboot before migrating them.

```sh
sudo bash <<'BASH'
set -eu
mountpoint -q /persist
for service in rss-archive-proxy rss-archive-proxy-business-post; do
  if mountpoint -q /var/lib/private/"$service"; then
    echo "Already mounted: $service; this is a first-rollout command." >&2
    exit 1
  fi
done
systemctl stop rss-archive-proxy.service rss-archive-proxy-business-post.service
install -d -m 0700 /persist/var/lib/private
for service in rss-archive-proxy rss-archive-proxy-business-post; do
  install -d /persist/var/lib/private/"$service"
done
install -d /persist/var/lib/lastlog /persist/var/lib/systemd/timers
for src in /var/lib/private/rss-archive-proxy/cache.json \
           /var/lib/private/rss-archive-proxy-business-post/cache.json \
           /var/lib/lastlog/lastlog2.db \
           /var/lib/lastlog/lastlog2.db-wal \
           /var/lib/lastlog/lastlog2.db-journal \
           /var/lib/systemd/timers/stamp-nix-gc.timer \
           /var/lib/systemd/timers/stamp-fstrim.timer; do
  test -f "$src" || continue
  dst=/persist"$src"
  if test -e "$dst" || test -L "$dst"; then
    cmp -s -- "$src" "$dst" || { echo "Different existing copy: $dst" >&2; exit 1; }
  else
    cp -aT -- "$src" "$dst"
  fi
done
BASH
```

From this repository, run `sudo nixos-rebuild switch --flake .#whiteforest`
while the proxies are stopped. Verify both private state directories are
bind-mounted and start both services if still stopped. If postponing the
switch, restart the proxies on the old generation, then stop them and recheck
the copies before activating. Keep the old backing data during rollout.

### Application upgrade notes

- **Ghidra:** Launch `ghidra` for the GUI. The separate headless OpenCode bridge
  is disabled by default and uses stdio only; no Ghidra GUI extension is needed.
  After activation, open a fresh login shell. In a trusted project, add this to
  its `opencode.jsonc` and replace the path with an absolute path to a locally
  built, unstripped ELF:

  ```jsonc
  {
    "$schema": "https://opencode.ai/config.json",
    "mcp": {
      "servers": {
        "ghidra": {
          "type": "local",
          "command": ["ghidra-inspect-mcp", "/absolute/path/to/your/binary"],
          "disabled": false
        }
      }
    }
  }
  ```

  Check `/mcps`, then ask OpenCode to inspect a named function. The bridge
  analyzes a snapshot of the ELF (up to 64 MiB) taken at connection time without
  running or modifying the original. Reconnect after rebuilding. Tool results
  can be sent to your configured model provider. For optimization
  practice, build the same small program at `-O0` and `-O3`, compare the emitted
  instructions, and benchmark both builds to check whether the changes help.
- **REA:** `rea --help` lists commands; `rea mcp` starts a stdio MCP server.
  Installation does not run `rea setup`, register agents, or install analysis
  engines. [REA 6.9](https://github.com/morluto/rea/releases/tag/rea-agents-6.9.0)
  renames `compare-bundles` to `compare`; `rea mcp add --command` accepts only
  local stdio launchers; settings clients use `update_mode` / `pending_restart`.
  Existing captures, snapshots and registrations are not migrated automatically.
  Follow the release notes for recapture or reconciliation. `rea doctor --json`
  reports that NixOS is not a supported upstream host; Hopper/Ghidra features
  require separately configured engines.
- **Sonora:** Select TIDAL in Sonora and authorize it in the browser. The old
  Chrome session is not imported.
- **BedrockOnLinux:** Run `bedrock-on-linux` or select it from the application
  menu, sign in with the Microsoft account that owns Minecraft for Windows,
  choose a version and press **PLAY**. The launcher downloads the Windows GDK
  edition and gets its license from Microsoft; it is not the Android edition
  and needs no Google Play purchase. It runs in upstream's `steam-run` wrapper
  with its managed WineGDK/GDK-Proton engine. The local wrapper sets
  `NIXOS_XDG_OPEN_USE_PORTAL` so links and folders open on the host: the private
  `/tmp` in `steam-run` hides Helium's existing instance socket.
- **Prism Java:** Prism remains the Java Edition launcher and defaults to
  Temurin 21; optional GraalVM 17 uses Nixpkgs. Before switching either host,
  point any instance using the retired, unmaintained GraalVM CE 21.0.2 link
  at a maintained Java 21 runtime.

## Verification

[`tests/default.nix`](../tests/default.nix) wires up Linux and Darwin export
evaluation, headless composition, autostart and preservation assertions, and
executable fixtures for password migration, Miniflux, Proton Drive sync, Git
hooks, editor startup/keymaps and URL privacy. `--no-build` does not execute
those fixtures. Use temporary state and log paths for manual editor checks.
[`tests/snapshot.nix`](../tests/snapshot.nix) can compare host configuration
selections with a checkout using the same lock. No check substitutes for
live login, connectivity, screen sharing, hardware or reboot testing.
