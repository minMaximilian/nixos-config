{fetchurl}: {
  # Search plugins fetched from upstream at build time — no vendored .py files.
  # Sources: https://github.com/qbittorrent/search-plugins/wiki/Unofficial-search-plugins
  #
  # NOTE: Bitmagnet, Knaben, and kickasstorrents.ws do not have public
  # qBittorrent search plugins available. The user's list likely came from
  # Jackett/Prowlarr indexers. Use Jackett for those if needed.
  plugins = {
    ## — Anime / Manga / Books —
    # Nyaa.si — anime, manga, music, light novels, software
    nyaasi = fetchurl {
      url = "https://raw.githubusercontent.com/MadeOfMagicAndWires/qBit-plugins/f84b6cb5efe38f60f9d64c718392fd2ae41383a3/engines/nyaasi.py";
      hash = "sha256-izjet9IthsPWQwDNWNVYECYOphuWsP1VLDdIIB3kTkY=";
    };

    ## — General Purpose —
    # 1337x — movies, tv, music, games, anime, software
    leetx = fetchurl {
      url = "https://raw.githubusercontent.com/v1k45/1337x-qBittorrent-search-plugin/19345b974a3fa94a85bec58ddab8297273d96708/leetx.py";
      hash = "sha256-lLIrL8b+yBwf1/oiHMNEPaFW3c94a57NsM+UQ49tPXs=";
    };
    # TorrentGalaxy — movies, tv, games, music, anime, software
    torrentgalaxy = fetchurl {
      url = "https://raw.githubusercontent.com/nindogo/qbtSearchScripts/2c87b13668acfd5fd26c743be346b57ecffa263b/torrentgalaxy.py";
      hash = "sha256-lEjL68JOvy219CLU4K4TkXuFEqgtRluiftrVggLdwy4=";
    };
    # ThePirateBay — general purpose (LightDestory)
    thepiratebay = fetchurl {
      url = "https://raw.githubusercontent.com/LightDestory/qBittorrent-Search-Plugins/0d3b18677c6f059031149abc7c2f46e994354298/src/engines/thepiratebay.py";
      hash = "sha256-Co6D7q8VqmWnFIKNKO+bapkTnG4FYphnHUodXGp0N9U=";
    };
    # KickassTorrents (katcr.to) — general purpose
    kickasstorrents = fetchurl {
      url = "https://raw.githubusercontent.com/LightDestory/qBittorrent-Search-Plugins/0d3b18677c6f059031149abc7c2f46e994354298/src/engines/kickasstorrents.py";
      hash = "sha256-s+n3FPBpNqkYWzpUvVim9CMNE9E3jYcBIoTylVv2jWk=";
    };
    # BitSearch — torrent meta-search (BurningMop, Jan 2026)
    bitsearch = fetchurl {
      url = "https://raw.githubusercontent.com/BurningMop/qBittorrent-Search-Plugins/2b67ecd620d17a0e96805fca1fb1d350b0801da6/bitsearch.py";
      hash = "sha256-IbhW8C68woSXoCBTnoDTR9XfW24taZfULLX52QqyqJU=";
    };
    # SolidTorrents — privacy-friendly meta search
    solidtorrents = fetchurl {
      url = "https://raw.githubusercontent.com/BurningMop/qBittorrent-Search-Plugins/2b67ecd620d17a0e96805fca1fb1d350b0801da6/solidtorrents.py";
      hash = "sha256-txRD/bZ/NxTHIvLveIbON225TV15G0f7Jnz7NVmx/6A=";
    };
    # TorrentDownload — general purpose aggregator
    torrentdownload = fetchurl {
      url = "https://raw.githubusercontent.com/LightDestory/qBittorrent-Search-Plugins/0d3b18677c6f059031149abc7c2f46e994354298/src/engines/torrentdownload.py";
      hash = "sha256-T3+LAlwl1qc9IKNL78wgZCHn509v9gephb8tybzvaqc=";
    };

    ## — Specialised —
    # YTS — high-quality movie torrents
    yts = fetchurl {
      url = "https://codeberg.org/lazulyra/qbit-plugins/raw/commit/2537f6ddeeea10a8580c1ff0a49769941c5edc38/yts/yts.py";
      hash = "sha256-ywZjGbX2CSYhsh3rxDA9k3us0r2u9kPxdApRYUXL+54=";
    };
    # EZTV — TV shows (official qBittorrent plugin)
    eztv = fetchurl {
      url = "https://raw.githubusercontent.com/qbittorrent/search-plugins/0635b77ad09c36d4deca55ea044374ea66a18b94/nova3/engines/eztv.py";
      hash = "sha256-IqBRrp3mQDpXNVQMB0t41OskfenWNm74ltx1C4xRxLs=";
    };
    # LimeTorrents — general purpose (LightDestory, Jun 2025)
    limetorrents = fetchurl {
      url = "https://raw.githubusercontent.com/LightDestory/qBittorrent-Search-Plugins/0d3b18677c6f059031149abc7c2f46e994354298/src/engines/limetorrents.py";
      hash = "sha256-1aaN2+dE10MsXcH+di4KbBME5YQVSGr4grIyFKdY22Q=";
    };
    # AudioBook Bay — ebooks and audiobooks
    audiobookbay = fetchurl {
      url = "https://raw.githubusercontent.com/nklido/qBittorrent_search_engines/a1942e0ab644fcfa366ab6797b294d4f53cd3d72/engines/audiobookbay.py";
      hash = "sha256-qBXBbaVw5YseuiEdS9H77oNd3c2ef5oaxj177L9By14=";
    };
  };
}
