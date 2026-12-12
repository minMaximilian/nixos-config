{pkgs}: {
  default = pkgs.mkShell {
    packages = [pkgs.alejandra pkgs.nixd];
  };

  minecraft = let
    # IntelliJ needs unfree packages. The Minecraft client needs AWT.
    unfree = import pkgs.path {
      inherit (pkgs.stdenv.hostPlatform) system;
      config.allowUnfree = true;
    };
    java = pkgs.jdk21;
    libs = import ./lib/minecraft-libraries.nix {
      inherit pkgs;
      withUdev = true;
    };
  in
    pkgs.mkShell {
      packages = [java pkgs.git pkgs.zenity unfree.jetbrains.idea];
      buildInputs = libs;
      env = {
        LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath libs;
        JAVA_HOME = java.home;
        # Use the Wayland-capable GLFW instead of LWJGL's bundled copy.
        JAVA_TOOL_OPTIONS = "-Dorg.lwjgl.glfw.libname=libglfw.so";
      };
    };
}
