{
  pkgs,
  localPackages,
  inputs ? {},
  ...
}: let
  zigPackage =
    if inputs ? zig-overlay
    then inputs.zig-overlay.packages.${pkgs.stdenv.hostPlatform.system}.master
    else pkgs.zig;
in {
  imports = [
    ./base.nix
    ../../modules/home/core/claude-code
    ../../modules/home/core/intellij
  ];

  home.packages = with pkgs; [
    go
    gopls
    go-tools
    devenv
    packwiz
    ghidra-bin
    localPackages.rea
    localPackages.ghidra-inspect-mcp
    localPackages.codex
    jdk17
    zigPackage

    odin
    ols
    clang
    lld
    pkg-config
    sdl3
    shaderc
    glslang
    spirv-tools
    vulkan-headers
    vulkan-loader
    vulkan-tools
    vulkan-validation-layers
  ];
  home.sessionVariables.VK_LAYER_PATH = "${pkgs.vulkan-validation-layers}/share/vulkan/explicit_layer.d";
  home.file = {
    ".codex/AGENTS.md".text = builtins.readFile ../../modules/home/core/agent-rules/instructions.md;
    ".local/share/java/temurin-17".source = pkgs.temurin-bin-17;
    ".local/share/java/temurin-21".source = pkgs.temurin-bin-21;
  };

  programs.opencode = {
    enable = true;
    package = localPackages.opencode;
    mutableSettings = true;
    cli.tabs.mode = "off";
    settings.mcp.servers.ghidra = {
      type = "local";
      command = ["${localPackages.ghidra-inspect-mcp}/bin/ghidra-inspect-mcp"];
      disabled = true;
    };
  };
  myOptions = {
    neovim.debug.enable = true;
    neovim.godot.enable = true;
  };
}
