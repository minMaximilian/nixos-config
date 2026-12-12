{
  config,
  lib,
  pkgs,
  ...
}: let
  feeds = config.myOptions.miniflux.feeds;
  inherit (config.services.miniflux) adminCredentialsFile;
  address = "127.0.0.1:8070";
  host = "miniflux.localhost";
  opml = import ./opml.nix {inherit lib;} feeds;
  categories = builtins.listToAttrs (lib.concatLists (lib.mapAttrsToList
    (category: sources: lib.mapAttrsToList (_: url: lib.nameValuePair url category) sources)
    feeds));
  sync = pkgs.writeShellApplication {
    name = "miniflux-sync-feeds";
    runtimeInputs = [pkgs.coreutils pkgs.curl pkgs.jq];
    text = builtins.readFile ./sync-feeds.sh;
  };
in {
  options.myOptions.miniflux.feeds = lib.mkOption {
    type = with lib.types; attrsOf (attrsOf str);
    description = "Feed URLs grouped by category and display name.";
  };

  config = {
    services.miniflux = {
      enable = true;
      config = {
        FETCHER_ALLOW_PRIVATE_NETWORKS = "1";
        # YouTube sometimes returns several consecutive 404s for valid feeds.
        POLLING_PARSING_ERROR_LIMIT = "0";
        LISTEN_ADDR = address;
        BASE_URL = "http://${host}";
      };
    };
    services.caddy = {
      enable = true;
      virtualHosts = lib.genAttrs ["http://${host}" "http://:80"] (_: {
        extraConfig = ''
          reverse_proxy ${address}
        '';
      });
    };
    networking.hosts."127.0.0.1" = [host];

    systemd.services.miniflux-sync-feeds = {
      description = "Sync declarative feeds to Miniflux";
      after = ["miniflux.service" "network.target"];
      requires = ["miniflux.service"];
      wantedBy = ["multi-user.target"];
      environment = {
        MINIFLUX_URL = "http://${address}";
        OPML_FILE = pkgs.writeText "miniflux-feeds.opml" opml;
        FEED_CATEGORY_MAP = pkgs.writeText "miniflux-feed-category-map.json" (builtins.toJSON categories);
      };
      serviceConfig = {
        Type = "oneshot";
        EnvironmentFile = adminCredentialsFile;
        ExecStart = lib.getExe sync;
        RemainAfterExit = true;
      };
    };
  };
}
