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

Whiteforest uses the Hyprland portal's
[`screencopy.force_shm`](https://wiki.hypr.land/Hypr-Ecosystem/xdg-desktop-portal-hyprland/#configuration)
setting for screen sharing. Its Electron capture path fails to import DMA-BUF
frames (`EGL_BAD_MATCH`), leaving Vesktop without a video stream. Shared-memory
capture avoids that path but can cost more CPU at high resolutions; Ravenholm
retains the default DMA-BUF path. After rebuilding Whiteforest, fully quit Vesktop,
restart the portals with
`systemctl --user restart xdg-desktop-portal-hyprland.service xdg-desktop-portal.service`,
then reopen Vesktop. Restarting the portals ends any active screen shares.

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
