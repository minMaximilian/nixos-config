{config}: let
  system = config.preservation.preserveAt."/persist";
  state = system.users.max;
  home = config.home-manager.users.max;
  bindMounts = map (mount: mount.where) config.systemd.mounts;
  includes = targets: paths: builtins.all (path: builtins.elem path targets) paths;
  excludes = targets: paths: builtins.all (path: !(builtins.elem path targets)) paths;
  directories = map (entry: entry.directory) state.directories;
  private = map (entry: entry.directory) (builtins.filter (entry: entry.mode == "0700") state.directories);
  files = map (entry: entry.file) state.files;
  generated = home.xdg.configFile;
in
  assert config.preservation.enable;
  assert includes private (map (path: "/home/max/${path}") [
    ".ssh"
    ".gnupg"
    ".local/share/keyrings"
    ".config/rclone"
    ".claude"
    ".codex"
    ".config/opencode"
    ".local/share/opencode"
    ".local/state/opencode"
  ]);
  assert includes bindMounts private;
  assert includes bindMounts [
    "/home/max/Documents"
    "/home/max/workspace"
    "/home/max/.local/share/Steam"
    "/home/max/.config/Signal"
    "/home/max/.config/unity3d/IronOak Games/FTK/save"
    "/home/max/.config/unity3d/PlayStack/The Case of the Golden Idol"
    "/home/max/.config/sonora"
    "/home/max/.config/ghidra"
    "/home/max/.local/share/sonora"
    "/home/max/.cache/JetBrains/${home.myOptions.intellij.configDir}/LocalHistory"
    "/var/lib/private/rss-archive-proxy"
    "/var/lib/private/rss-archive-proxy-business-post"
    "/var/lib/lastlog"
    "/var/lib/systemd/timers"
  ];
  assert excludes bindMounts [
    "/etc/NetworkManager/system-connections"
    "/var/lib/NetworkManager"
    "/var/lib/rss-archive-proxy"
    "/var/lib/rss-archive-proxy-business-post"
    "/home/max/.claude.json"
    "/home/max/.config/dconf"
    "/home/max/.config/solaar"
    "/home/max/.config/tidal"
    "/home/max/.gradle"
    "/home/max/.local/share/uv"
    "/home/max/.local/state/nix"
  ];
  assert builtins.any (entry: entry.file == "/var/lib/NetworkManager/secret_key" && entry.how == "symlink") system.files;
  assert builtins.elem "/home/max/.config/qBittorrent" directories;
  assert builtins.elem "/home/max/.local/share/qBittorrent" directories;
  assert !(builtins.elem "/home/max/.local/share/qBittorrent/BT_backup" directories);
  assert !(builtins.elem "/home/max/.config/qBittorrent/qBittorrent.conf" files);
  assert !(builtins.elem "/home/max/.config/qBittorrent/qBittorrent-data.conf" files);
  assert generated."qBittorrent/qBittorrent.conf".force;
  assert generated."qBittorrent/qBittorrent-data.conf".force; true
