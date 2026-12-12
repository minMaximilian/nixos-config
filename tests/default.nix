{
  self,
  inputs,
  system,
  pkgs,
}: let
  inherit (pkgs) lib;
  inherit (self) nixosConfigurations;
  fixture = name: nativeBuildInputs: script:
    pkgs.runCommand name {inherit nativeBuildInputs;} ''
      ${script}
      touch "$out"
    '';
  evaluation = name: condition: assert condition; fixture name [] "";
  opml = import ../modules/nixos/miniflux/opml.nix {inherit lib;} (import ./miniflux-feeds.nix);
  hook = import ./git-hook.nix {inherit lib;};
in {
  rss-archive-proxy = pkgs.callPackage ../packages/rss-archive-proxy {};
  persistence-audit = fixture "persistence-audit-tests" [pkgs.python3] ''
    python3 -B ${./test_audit_persistence.py} ${../scripts/audit-persistence.py}
  '';
  autostart = evaluation "autostart-session-check" (lib.all (host:
    import ./autostart.nix {home = host.config.home-manager.users.max;})
  (lib.attrValues nixosConfigurations));
  preservation = evaluation "preservation-inventory-check" (import ./preservation.nix {
    inherit (nixosConfigurations.whiteforest) config;
  });
  home-module-evaluation = evaluation "home-module-evaluation" (lib.all
    (system: import ./home-modules.nix {inherit inputs system;})
    [system "aarch64-darwin"]);
  headless-evaluation = evaluation "headless-evaluation" (import ./headless.nix {inherit inputs system;});

  password-migration = fixture "password-migration-tests" (with pkgs; [bash coreutils gawk]) ''
    bash ${./password-migration.sh} ${../scripts/migrate-shadow-to-passwords.sh}
  '';
  proton-drive-sync = fixture "proton-drive-sync-tests" (with pkgs; [bash coreutils python3 rclone]) ''
    python3 ${./proton-drive-sync.py} ${../hosts/whiteforest/proton-drive-sync.sh}
  '';
  miniflux = fixture "miniflux-tests" (with pkgs; [bash coreutils jq python3]) ''
    python3 ${./miniflux.py} ${pkgs.writeText "miniflux-test.opml" opml} ${../modules/nixos/miniflux/sync-feeds.sh}
  '';
  git-hooks = fixture "git-hook-tests" (with pkgs; [python3 git bash]) ''
    python3 ${./test_git_hook.py} ${pkgs.writeText "test-pre-commit" hook}
  '';
  editor =
    fixture "editor-smoke-test" [
      pkgs.git
      nixosConfigurations.ravenholm.config.home-manager.users.max.nixCats.out.packages.nixcats-nvim
    ] ''
      export XDG_STATE_HOME="$TMPDIR/state" XDG_DATA_HOME="$TMPDIR/data"
      export XDG_CACHE_HOME="$TMPDIR/cache" NVIM_LOG_FILE="$TMPDIR/nvim.log"
      mkdir -p modules/home/core
      ln -s ${../modules/home/core/neovim} modules/home/core/neovim
      nvim --headless -u NONE -c 'luafile ${./editor-smoke.lua}'
    '';
  url-privacy = fixture "url-privacy-tests" [pkgs.python3] ''
    python3 -B -m unittest discover -s ${../packages/url-privacy} -p 'test_*.py' -v
  '';
}
