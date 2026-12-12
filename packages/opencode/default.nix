{
  lib,
  stdenv,
  opencode,
  fetchFromGitHub,
}: let
  version = "2.4.6";
in
  # Apply only to the older node_modules recipe; see https://github.com/NixOS/nixpkgs/pull/598317.
  if lib.versionOlder opencode.version version && opencode ? node_modules
  then
    opencode.overrideAttrs (_: previous: {
      inherit version;
      src = fetchFromGitHub {
        owner = "anomalyco";
        repo = "opencode";
        tag = "v${version}";
        hash = "sha256-u/JtO1RytUbGYOaUImBDfVro8cAyxd5Crcr5tAmgxk0=";
      };
      buildPhase = let
        flags = "--single --skip-install";
      in
        assert lib.assertMsg (lib.hasInfix flags previous.buildPhase) "Recheck the OpenCode build flags in Nixpkgs";
          lib.replaceString flags "${flags} --skip-ripgrep" previous.buildPhase;
      node_modules = previous.node_modules.overrideAttrs {
        outputHash =
          if stdenv.hostPlatform.isLinux
          then "sha256-Q7UzaWRy2dJAl+0UcyFsGFQsNZyhmJOPi9PBUWfIahI="
          else "sha256-N6QnAyr815WiUJfmTRF/NRxUX+rm/E0qtkn6+/Pd5c4=";
      };
    })
  else opencode
