{config, ...}: let
  private = directory: {
    inherit directory;
    mode = "0700";
  };
  idea = config.home-manager.users.max.myOptions.intellij.configDir;
in {
  # Migrate live state before adding a bind mount; see docs/ARCHITECTURE.md.
  preservation.preserveAt."/persist".users.max.directories = [
    (private ".ssh")
    (private ".gnupg")
    (private ".local/share/keyrings")
    (private ".config/rclone")
    ".config/net.imput.helium"
    ".local/share/komikku"
    (private ".local/share/reolink")

    # Keep both mixed-state parents for resume databases, sidecars and RSS.
    # Home Manager replaces only the two managed .conf files and plugin links.
    ".config/qBittorrent"
    ".local/share/qBittorrent"
    ".config/aseprite"
    ".config/Blockbench"
    ".config/GIMP"
    ".config/libreoffice"
    ".config/obs-studio"

    # Games, launcher profiles, Wine prefixes and saves outside Steam.
    ".config/r2modmanPlus-local"
    ".local/share/Steam"
    ".local/share/PrismLauncher"
    (private ".local/share/statlocker-companion")
    (private ".local/share/com.statlocker.companion")
    (private ".local/share/dev.stormix.deadlock-mod-manager")
    (private ".config/dev.stormix.deadlock-mod-manager")
    (private ".local/share/bedrock-on-linux")
    (private ".config/bedrock-on-linux")
    ".local/share/Paradox Interactive"
    ".local/share/Tabletop Simulator"
    ".local/share/SlayTheSpire2"
    ".config/VintagestoryData"
    ".config/unity3d/IronOak Games/FTK/save"
    ".config/unity3d/PlayStack/The Case of the Golden Idol"
    ".config/Ryujinx"

    ".config/Signal"
    ".config/vesktop"
    ".config/TeamSpeak"
    "Documents"
    "Downloads"
    "Pictures"
    "Videos"
    "Music"
    "workspace"

    # Only LocalHistory is irreplaceable in the versioned IDE cache.
    ".config/JetBrains"
    ".local/share/JetBrains"
    (private ".cache/JetBrains/${idea}/LocalHistory")
    ".java/.userPrefs" # JetBrains license and EULA state
    ".local/state/noctalia"
    ".local/share/fish"
    ".local/share/direnv"
    ".local/share/zoxide"
    ".cache/zellij" # Serialized sessions
    ".local/share/zellij"
    ".local/state/wireplumber"
    (private ".config/sonora")
    (private ".local/share/sonora")

    # Directory mounts allow atomic credential and database replacement.
    (private ".claude")
    (private ".codex")
    (private ".config/opencode")
    (private ".local/share/opencode")
    (private ".local/state/opencode")
    (private ".config/ghidra")
    ".rea"
  ];
}
