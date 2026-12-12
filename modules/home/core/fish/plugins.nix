{pkgs}: [
  {
    name = "pure";
    inherit (pkgs.fishPlugins.pure) src;
  }
  {
    name = "fzf.fish";
    inherit (pkgs.fishPlugins.fzf-fish) src;
  }
]
