{config}: let
  state = config.preservation.preserveAt."/persist".users.max;
  directories = map (entry: entry.directory) state.directories;
  files = map (entry: entry.file) state.files;
  generated = config.home-manager.users.max.xdg.configFile;
in
  assert config.preservation.enable;
  assert builtins.elem "/home/max/.config/qBittorrent" directories;
  assert builtins.elem "/home/max/.local/share/qBittorrent" directories;
  assert !(builtins.elem "/home/max/.local/share/qBittorrent/BT_backup" directories);
  assert !(builtins.elem "/home/max/.config/qBittorrent/qBittorrent.conf" files);
  assert !(builtins.elem "/home/max/.config/qBittorrent/qBittorrent-data.conf" files);
  assert generated."qBittorrent/qBittorrent.conf".force;
  assert generated."qBittorrent/qBittorrent-data.conf".force; true
