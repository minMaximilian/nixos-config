{pkgs, ...}: {
  imports = [
    ./base.nix
    ../../modules/home/core/agent-rules
    ../../modules/home/core/claude-code
    ../../modules/home/core/codex
    ../../modules/home/core/omp
    ../../modules/home/core/odin
    ../../modules/home/core/zig
    ../../modules/home/core/intellij
    ../../modules/home/core/java
  ];
  home.packages = with pkgs; [go gopls go-tools devenv packwiz];
  myOptions = {
    agentRules.enable = true;
    claude-code.enable = true;
    codex.enable = true;
    omp.enable = true;
    odin.enable = true;
    zig.enable = true;
    intellij.enable = true;
    java.enable = true;
    neovim.debug.enable = true;
    neovim.godot.enable = true;
  };
}
