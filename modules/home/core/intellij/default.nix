{
  config,
  pkgs,
  lib,
  inputs ? {},
  ...
}: let
  inherit (lib) mkEnableOption mkOption mkIf types;
  cfg = config.myOptions.intellij;
  hasJetbrainsPlugins = inputs ? nix-jetbrains-plugins;
  system = pkgs.stdenv.hostPlatform.system;
  ideaPlugins =
    if hasJetbrainsPlugins
    then inputs.nix-jetbrains-plugins.plugins.${system}.idea.${cfg.ideaVersion}
    else {};
  resolvedPlugins = map (id: ideaPlugins.${id}) cfg.plugins;

  ideaPackage = pkgs.callPackage ../../../../packages/intellij {
    package = cfg.package;
    plugins = lib.optionals hasJetbrainsPlugins resolvedPlugins;
  };
in {
  imports = [../ideavim];

  options.myOptions.intellij = {
    enable = mkEnableOption "IntelliJ IDEA for Minecraft development";

    package = mkOption {
      type = types.package;
      default = pkgs.jetbrains.idea;
      description = "The IntelliJ IDEA package to use.";
    };

    ideaVersion = mkOption {
      type = types.str;
      default = cfg.package.version;
      description = ''
        The IDEA version to match plugins against.
        Must match a version in nix-jetbrains-plugins.
      '';
    };

    configDir = mkOption {
      type = types.str;
      default = "IntelliJIdea${lib.versions.majorMinor cfg.package.version}";
      description = ''
        The JetBrains config directory name under ~/.config/JetBrains/.
        Defaults to IntelliJIdea<major.minor> for the selected IDEA package.
      '';
    };

    plugins = mkOption {
      type = types.listOf types.str;
      default = [
        "IdeaVIM"
        "com.demonwav.minecraft-dev"
        "google-java-format"
      ];
      description = ''
        List of JetBrains Marketplace plugin IDs to install.
        Find IDs at the bottom of plugin pages on https://plugins.jetbrains.com
      '';
    };
  };

  config = mkIf cfg.enable {
    myOptions.ideavim.enable = lib.mkDefault true;
    home.packages = [ideaPackage];

    home.file = {
      ".config/JetBrains/${cfg.configDir}/codestyles/GoogleStyle.xml".source = ./codestyle.xml;
      ".config/JetBrains/${cfg.configDir}/options/code.style.schemes.xml".text = ''
        <application>
          <component name="CodeStyleSchemeSettings">
            <option name="PREFERRED_PROJECT_CODE_STYLE" value="GoogleStyle" />
            <option name="CURRENT_SCHEME_NAME" value="GoogleStyle" />
          </component>
        </application>
      '';
      ".config/JetBrains/${cfg.configDir}/options/actions-on-save.xml".text = ''
        <application>
          <component name="ActionsOnSaveManager">
            <action id="ReformatCodeOnSave" enabled="true" />
            <action id="OptimizeImportsOnSave" enabled="true" />
          </component>
        </application>
      '';
      ".config/JetBrains/${cfg.configDir}/options/editor.xml".text = ''
        <application>
          <component name="CodeInsightSettings">
            <option name="ADD_UNAMBIGIOUS_IMPORTS_ON_THE_FLY" value="true" />
            <option name="OPTIMIZE_IMPORTS_ON_THE_FLY" value="true" />
          </component>
        </application>
      '';
      ".config/JetBrains/${cfg.configDir}/options/google-java-format.xml".text = ''
        <application>
          <component name="GoogleJavaFormatSettings">
            <option name="enabled" value="true" />
          </component>
        </application>
      '';
      ".config/JetBrains/${cfg.configDir}/idea64.vmoptions".text = ''
        --add-exports=jdk.compiler/com.sun.tools.javac.api=ALL-UNNAMED
        --add-exports=jdk.compiler/com.sun.tools.javac.code=ALL-UNNAMED
        --add-exports=jdk.compiler/com.sun.tools.javac.file=ALL-UNNAMED
        --add-exports=jdk.compiler/com.sun.tools.javac.parser=ALL-UNNAMED
        --add-exports=jdk.compiler/com.sun.tools.javac.tree=ALL-UNNAMED
        --add-exports=jdk.compiler/com.sun.tools.javac.util=ALL-UNNAMED
      '';
    };
  };
}
