{
  description = "NixOS configuration flake";

  inputs = {
    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs.follows = "nixpkgs-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    stylix.url = "github:danth/stylix";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    nixCats.url = "github:BirdeeHub/nixCats-nvim";

    nix-jetbrains-plugins.url = "github:nix-community/nix-jetbrains-plugins";

    nixcord.url = "github:4evy/nixcord";
    nixcord.inputs.nixpkgs.follows = "nixpkgs";

    noctalia.url = "github:noctalia-dev/noctalia";
    noctalia.inputs.nixpkgs.follows = "nixpkgs";

    bedrock-on-linux.url = "github:Wyze3306/BedrockOnLinux/v3.0.0";
    bedrock-on-linux.inputs.nixpkgs.follows = "nixpkgs";

    sonora.url = "github:sonorahq/sonora/stable";

    disko.url = "github:nix-community/disko/v1.13.0";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    preservation.url = "github:nix-community/preservation";

    neovim-nightly.url = "github:nix-community/neovim-nightly-overlay";

    zig-overlay.url = "github:mitchellh/zig-overlay";
    zig-overlay.inputs.nixpkgs.follows = "nixpkgs";

    zls-overlay.url = "github:zigtools/zls";
    zls-overlay.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    ...
  }: let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    host = module:
      nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};
        modules = [module];
      };
  in {
    nixosConfigurations = {
      whiteforest = host ./hosts/whiteforest/configuration.nix;
      ravenholm = host ./hosts/ravenholm/configuration.nix;
    };
    homeModules = import ./modules/home/exports.nix;
    packages.${system} = {
      inherit (inputs.disko.packages.${system}) disko;
      inherit (pkgs) age;
      audit-persistence = pkgs.writers.writePython3Bin "audit-persistence" {
        doCheck = false;
      } (builtins.readFile ./scripts/audit-persistence.py);
    };
    formatter.${system} = pkgs.alejandra;
    devShells.${system} = import ./shells.nix {inherit pkgs;};
    checks.${system} = import ./tests {inherit self inputs system pkgs;};
  };
}
