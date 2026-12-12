{
  inputs,
  system,
}: let
  lib = inputs.nixpkgs.lib;
  pkgs = import inputs.nixpkgs {inherit system;};
  modules = import ../modules/home/exports.nix;
  homeDirectory =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "/Users/work"
    else "/home/work";
  evaluate = names: enabled: extraSpecialArgs:
    inputs.home-manager.lib.homeManagerConfiguration {
      inherit pkgs extraSpecialArgs;
      modules =
        map (name: modules.${name}) names
        ++ [
          {
            home = {
              username = "work";
              inherit homeDirectory;
              stateVersion = "25.11";
            };
            myOptions = lib.genAttrs enabled (_: {enable = true;});
          }
        ];
    };
  names = builtins.attrNames modules;
  nixCatsArgs.inputs = {inherit (inputs) nixCats;};
  standalone =
    lib.genAttrs names (name:
      evaluate [name] [name] (lib.optionalAttrs (name == "neovim") nixCatsArgs));
  defaults = evaluate names [] {};
  missingInput = evaluate ["neovim"] ["neovim"] {};
  allEnabled = evaluate names names nixCatsArgs;
  configurations = builtins.attrValues standalone ++ [allEnabled defaults];
  combined = allEnabled.config;
  hooks = standalone.git-hooks.config;
  templateDir = "${homeDirectory}/.config/git/templates";
in
  assert builtins.attrNames modules == ["fish" "git" "git-hooks" "ideavim" "neovim" "zellij"];
  assert builtins.all (name: !defaults.config.myOptions.${name}.enable) names;
  assert !(builtins.tryEval missingInput.activationPackage.drvPath).success;
  assert !hooks.programs.git.enable;
  assert hooks.home.sessionVariables.GIT_TEMPLATE_DIR == templateDir;
  assert hooks.xdg.configFile ? "git/templates";
  assert !(hooks.programs.fish.functions ? git-init-hooks);
  assert !(standalone.git.config.xdg.configFile ? "git/templates");
  assert !(standalone.git.config.programs.git.settings ? core.editor);
  assert !(standalone.fish.config.programs.fish.functions ? git-init-hooks);
  assert combined.programs.fish.functions ? git-init-hooks;
  assert combined.programs.git.settings.init.templateDir == templateDir;
  assert !(combined.home.sessionVariables ? GIT_TEMPLATE_DIR);
  assert (combined.programs.git.settings.user or {}) == {};
  assert combined.home.username == "work";
  assert combined.home.homeDirectory == homeDirectory;
  assert !(combined.wayland.windowManager.hyprland.enable or false);
  assert !(combined.myOptions.neovim.debug.enable);
  assert !(combined.myOptions.neovim.godot.enable);
    builtins.deepSeq (map (c: c.activationPackage.drvPath) configurations) true
