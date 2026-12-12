{
  config,
  pkgs,
  lib,
  inputs ? {},
  ...
}: let
  package = pkgs.jetbrains.idea;
  system = pkgs.stdenv.hostPlatform.system;
  plugins = inputs.nix-jetbrains-plugins.plugins.${system}.idea.${package.version};
  dir = ".config/JetBrains/${config.myOptions.intellij.configDir}";
  ideaPackage = pkgs.callPackage ../../../../packages/intellij {
    inherit package;
    plugins = lib.optionals (inputs ? nix-jetbrains-plugins) [
      plugins.IdeaVIM
      plugins."com.demonwav.minecraft-dev"
      plugins.google-java-format
    ];
  };
in {
  imports = [../ideavim];

  options.myOptions.intellij.configDir = lib.mkOption {
    type = lib.types.str;
    default = "IntelliJIdea${lib.versions.majorMinor package.version}";
    description = "Versioned JetBrains directory for IDEA settings and local history.";
  };

  config = {
    myOptions.ideavim.enable = lib.mkDefault true;
    home.packages = [ideaPackage];

    home.file = {
      "${dir}/codestyles/GoogleStyle.xml".source = ./codestyle.xml;
      "${dir}/options/code.style.schemes.xml".text = ''
        <application>
          <component name="CodeStyleSchemeSettings">
            <option name="PREFERRED_PROJECT_CODE_STYLE" value="GoogleStyle" />
            <option name="CURRENT_SCHEME_NAME" value="GoogleStyle" />
          </component>
        </application>
      '';
      "${dir}/options/actions-on-save.xml".text = ''
        <application>
          <component name="ActionsOnSaveManager">
            <action id="ReformatCodeOnSave" enabled="true" />
            <action id="OptimizeImportsOnSave" enabled="true" />
          </component>
        </application>
      '';
      "${dir}/options/editor.xml".text = ''
        <application>
          <component name="CodeInsightSettings">
            <option name="ADD_UNAMBIGIOUS_IMPORTS_ON_THE_FLY" value="true" />
            <option name="OPTIMIZE_IMPORTS_ON_THE_FLY" value="true" />
          </component>
        </application>
      '';
      "${dir}/options/google-java-format.xml".text = ''
        <application>
          <component name="GoogleJavaFormatSettings">
            <option name="enabled" value="true" />
          </component>
        </application>
      '';
      "${dir}/idea64.vmoptions".text = ''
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
