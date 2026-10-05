{
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook4,
  webkitgtk_4_1,
  libsoup_3,
  openssl,
  glib-networking,
  gst_all_1,
}:
stdenv.mkDerivation rec {
  pname = "deadlock-mod-manager";
  version = "1.1.0";

  src = fetchurl {
    url = "https://github.com/deadlock-mod-manager/deadlock-mod-manager/releases/download/v${version}/Deadlock.Mod.Manager_${version}_amd64.deb";
    hash = "sha256-GKHrDmjXlDZf9nvi6aczuT3gkCJG2Vaxe3PMZDAgUAk=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook4
  ];

  buildInputs = [
    webkitgtk_4_1
    libsoup_3
    openssl
    glib-networking
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
  ];

  unpackPhase = ''
    dpkg-deb -x $src .
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp -r usr/* $out/

    runHook postInstall
  '';
}
