{
  config,
  lib,
  pkgs,
  localPackages,
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkIf types;
  cfg = config.myOptions.qbittorrent;

  # Best public trackers from ngosang/trackerslist (updated 2026-07-05)
  defaultTrackers = [
    "udp://zer0day.ch:1337/announce"
    "udp://tracker.publictracker.xyz:6969/announce"
    "udp://tracker.opentrackr.org:1337/announce"
    "udp://open.demonii.com:1337/announce"
    "udp://open.stealth.si:80/announce"
    "udp://exodus.desync.com:6969/announce"
    "udp://tracker2.dler.org:80/announce"
    "udp://tracker.torrent.eu.org:451/announce"
    "udp://tracker.qu.ax:6969/announce"
    "udp://tracker.filemail.com:6969/announce"
    "udp://tracker.dler.org:6969/announce"
    "udp://tracker.bittor.pw:1337/announce"
    "udp://tracker.auctor.tv:6969/announce"
    "udp://tracker.004430.xyz:1337/announce"
    "udp://tracker-udp.gbitt.info:80/announce"
    "udp://torrents.tmtime.dev:6969/announce"
    "udp://torrentclub.online:54123/announce"
    "udp://t.overflow.biz:6969/announce"
    "udp://retracker01-msk-virt.corbina.net:80/announce"
    "udp://explodie.org:6969/announce"
  ];

  trackersString = lib.concatStringsSep "\\n" cfg.trackers;
in {
  options.myOptions.qbittorrent = {
    enable = mkEnableOption "qBittorrent torrent client";

    trackers = mkOption {
      type = types.listOf types.str;
      default = defaultTrackers;
      description = "List of tracker URLs to automatically add to new downloads.";
    };
  };

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      qbittorrent
      python3 # required for qBittorrent search engine plugins
    ];

    # Preconfigure qBittorrent to automatically add trackers to new downloads.
    # Declarative settings replace the existing config; mutable resume data is separate.
    xdg.configFile."qBittorrent/qBittorrent.conf" = {
      force = true;
      text = ''
        [LegalNotice]
        Accepted=true

        [BitTorrent]
        Session\AddTrackersEnabled=true
        Session\AdditionalTrackers=${trackersString}

        [Preferences]
        General\Locale=en
        Search\SearchEnabled=true
        Downloads\SavePath=${config.home.homeDirectory}/Downloads
        Downloads\PreAllocation=true
        Connection\UPnP=true
        Bittorrent\DHT=true
        Bittorrent\PeX=true
        Bittorrent\LSD=true
        Bittorrent\Encryption=1
        General\CloseToTray=true
        General\MinimizeToTray=true
      '';
    };

    xdg.configFile."qBittorrent/qBittorrent-data.conf" = {
      force = true;
      text = ''
        [Meta]
        MigrationVersion=6
      '';
    };

    # Search engine plugins — fetched from GitHub at build time.
    # Enable the Search tab in qBittorrent via View → Search Engine.
    xdg.dataFile = lib.mapAttrs' (name: src:
      lib.nameValuePair "qBittorrent/nova3/engines/${name}.py" {source = src;})
    localPackages.qbittorrent-search-plugins;
  };
}
