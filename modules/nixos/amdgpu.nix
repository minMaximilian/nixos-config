{pkgs, ...}: {
  boot.initrd.kernelModules = ["amdgpu"];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;

    extraPackages = with pkgs; [
      libvdpau-va-gl
      libva-vdpau-driver
      libva-utils
    ];
  };

  hardware.firmware = [pkgs.linux-firmware];

  environment.variables = {
    ROCM_PATH = "/opt/rocm";
    AMD_VULKAN_ICD = "RADV";
  };

  # OpenCL via ROCm runtime (registers rocmPackages.clr.icd)
  hardware.amdgpu.opencl.enable = true;

  # Many upstream binaries hard-code /opt/rocm. Expose a combined
  # tree containing the HIP runtime + common math libs there.
  systemd.tmpfiles.rules = let
    rocmEnv = pkgs.symlinkJoin {
      name = "rocm-combined";
      paths = with pkgs.rocmPackages; [
        rocblas
        hipblas
        clr
      ];
    };
  in ["L+    /opt/rocm   -    -    -     -    ${rocmEnv}"];

  # nix-ld lets dynamically-linked binaries built for "normal" Linux
  # (i.e. AMD's official torch wheels) find their interpreter + libs.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # C/C++ runtime
      stdenv.cc.cc.lib
      zlib
      zstd
      openssl

      # Graphics / DRM / ROCm runtime deps for /dev/kfd userspace
      libGL
      libdrm
      numactl
      elfutils

      # Common transitive deps of ML wheels
      glib
      libxml2
      libx11
      libxext
    ];
  };

  environment.systemPackages = with pkgs; [
    uv
    rocmPackages.rocminfo
    rocmPackages.rocm-smi
    clinfo
    amdgpu_top
  ];
}
