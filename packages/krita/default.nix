{
  appimageTools,
  fetchurl,
}: let
  krita = let
    pname = "krita";
    version = "5.3.4";
    src = fetchurl {
      url = "https://download.kde.org/stable/krita/${version}/krita-${version}-x86_64.AppImage";
      hash = "sha256-IXwvPPF8LGBN64cIJT7m0r2IT1CEJMIOeIxWLdxQ8k0=";
    };
    appimageContents = appimageTools.extract {inherit pname version src;};
  in
    appimageTools.wrapType2 {
      inherit pname version src;
      extraInstallCommands = ''
        mkdir -p $out/share
        cp -r ${appimageContents}/usr/share/{applications,icons} $out/share/
      '';
    };
in
  krita
