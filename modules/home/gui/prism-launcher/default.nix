{
  pkgs,
  localPackages,
  ...
}: {
  home.packages = [pkgs.prismlauncher];

  home.file = {
    ".local/share/java/temurin-8".source = pkgs.temurin-bin-8;
    ".local/share/java/graalvm-17".source = localPackages.graalvm17;
  };

  xdg.desktopEntries.prismlauncher = {
    name = "Minecraft";
    exec = "prismlauncher";
    terminal = false;
    categories = ["Game"];
    type = "Application";
    icon = "prismlauncher";
    genericName = "Minecraft Launcher";
  };

  xdg.configFile."PrismLauncher/prismlauncher.cfg" = {
    text = ''
      [General]
      AutoUpdate=true
      JavaPath=${pkgs.temurin-bin-21}/bin/java
      ModrinthEnabled=true
      CurseForgeEnabled=true
    '';
  };
}
