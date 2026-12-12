{
  pkgs,
  config,
  localPackages,
  lib,
  ...
}: let
  archiveStatePath = name: "/var/lib/private/${name}";
  archiveConfigs = {
    rss-archive-proxy = ./rss-archive-proxy.yaml;
    rss-archive-proxy-business-post = businessPostArchiveProxyConfig;
  };
  archiveServices = builtins.attrNames archiveConfigs;
  businessPostArchiveProxyConfig = pkgs.writeText "rss-archive-proxy-business-post.yaml" ''
    server:
      port: 8091
      host: "127.0.0.1"

    poll_interval: 30
    cache_path: "/var/lib/rss-archive-proxy-business-post/cache.json"

    feeds:
      - name: "Business Post"
        source_url: "https://www.businesspost.ie/rss-feed/all/"
        strategy: "archive.ph"
  '';
in {
  imports = [../../modules/nixos/miniflux];

  services.miniflux.adminCredentialsFile = "/persist/etc/miniflux/admin.env";
  system.preSwitchChecks.minifluxCredentials = ''
    file=${lib.escapeShellArg config.services.miniflux.adminCredentialsFile}
    if ! test -s "$file" || ! test "$(${pkgs.coreutils}/bin/stat -c '%u:%a' "$file")" = 0:600; then
      echo "Provision $file as root (0600) before switching; see docs/ARCHITECTURE.md." >&2
      exit 1
    fi
  '';

  # The proxies serve older articles from this history. Keep systemd's public
  # symlinks and dynamic UID handling; mount only the private backing paths.
  preservation.preserveAt."/persist".directories =
    map (name: {
      directory = archiveStatePath name;
      configureParent = true;
      parent.mode = "0700";
      # Do not let tmpfiles reset ownership while the service is running.
      user = "-";
      group = "-";
      mode = "-";
    })
    archiveServices;

  system.preSwitchChecks.rssArchiveHistory =
    lib.concatMapStringsSep "\n" (name: let
      source = "${archiveStatePath name}/cache.json";
    in ''
      if test -s ${source} && ! ${pkgs.diffutils}/bin/cmp -s ${source} /persist${source}; then
        echo "Copy the ${name} history before switching; see docs/ARCHITECTURE.md." >&2
        exit 1
      fi
    '')
    archiveServices;

  systemd.services =
    {
      caddy.unitConfig = {
        After = lib.mkForce ["" "network.target"];
        Requires = lib.mkForce [""];
      };
    }
    # One instance per feed: each proxy serves its entire cache.
    // lib.mapAttrs (name: file: {
      description = "RSS Archive Proxy (${name})";
      after = ["network.target"];
      wantedBy = ["multi-user.target"];
      unitConfig.RequiresMountsFor = archiveStatePath name;
      serviceConfig = {
        DynamicUser = true;
        ExecStart = "${localPackages.rss-archive-proxy}/bin/rss-archive-proxy -config ${file}";
        Restart = "on-failure";
        RestartSec = 10;
        StateDirectory = name;
      };
    })
    archiveConfigs;

  myOptions.miniflux.feeds = {
    News = {
      "RTÉ News" = "https://www.rte.ie/feeds/rss/?index=/news/";
      "The Irish Times" = "https://www.irishtimes.com/cmlink/the-irish-times-news-1.1319192";
      "Financial Times (archived)" = "http://127.0.0.1:8090/feed/financial-times";
      "Business Post (archived)" = "http://127.0.0.1:8091/feed/business-post";
    };
    Tech = {
      "Lobsters" = "https://lobste.rs/rss";
    };
    Podcasts = {
      "Lemonade Stand" = "https://www.youtube.com/feeds/videos.xml?channel_id=UCwVevVbti5Uuxj6Mkl5NHRA";
    };
    YouTube = {
      "Tom Scott" = "https://www.youtube.com/feeds/videos.xml?channel_id=UCBa659QWEk1AI4Tg--mrJ2A";
      "BeamBuddy" = "https://www.youtube.com/feeds/videos.xml?channel_id=UCTPQU7wiEr423xqD-2yJRBQ";
      "Super Eyepatch Wolf" = "https://www.youtube.com/feeds/videos.xml?channel_id=UCtGoikgbxP4F3rgI9PldI9g";
    };
    "Engineering Blogs" = {
      "Sean Goedecke" = "https://www.seangoedecke.com/rss.xml";
      "Paged Out!" = "https://pagedout.institute/rss.xml";
    };
  };
}
