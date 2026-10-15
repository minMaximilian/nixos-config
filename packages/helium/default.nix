{
  appimageTools,
  fetchurl,
  fetchzip,
  runCommand,
  jq,
  writeShellScriptBin,
}: let
  heliumPkg = appimageTools.wrapType2 rec {
    pname = "helium";
    version = "0.18.2.1";

    src = fetchurl {
      url = "https://github.com/imputnet/helium-linux/releases/download/${version}/${pname}-${version}-x86_64.AppImage";
      hash = "sha256-qm7EQA3TQT9d1eYzpRQI4HzT894GJlAc1OVc3RNk3iE=";
    };

    extraInstallCommands = let
      contents = appimageTools.extract {inherit pname version src;};
    in ''
      install -m 444 -D ${contents}/${pname}.desktop -t $out/share/applications
      cp -r ${contents}/usr/share/icons $out/share
    '';
  };

  clearUrlsSource = fetchzip {
    url = "https://github.com/ClearURLs/Addon/releases/download/1.27.3/ClearURLs.zip";
    hash = "sha256-cv9xCix68R4PU48bgMB32EJkLWF5NZ4dsqMBfGAi0ko=";
    stripRoot = false;
  };

  clearUrls = runCommand "clearurls-1.27.3-configured" {} ''
    cp -R ${clearUrlsSource} "$out"
    chmod -R u+w "$out"
    substituteInPlace "$out/clearurls.js" \
      --replace-fail \
      "let rules = data.providers[prvKeys[p]].getOrDefault('rules', []);" \
      "let rules = data.providers[prvKeys[p]].getOrDefault('rules', []); if (prvKeys[p] === 'instagram') rules.push('igsi');"
  '';

  libRedirectSource = fetchzip {
    url = "https://github.com/libredirect/browser_extension/releases/download/v3.4.0/libredirect-3.4.0.zip";
    hash = "sha256-p9QI6nCrV9J3MOhscPo5vuBxCgUVFpZeC2pjrfjohrE=";
    stripRoot = false;
  };

  libRedirect = runCommand "libredirect-3.4.0-configured" {nativeBuildInputs = [jq];} ''
    cp -R ${libRedirectSource} "$out"
    chmod -R u+w "$out"

    ${jq}/bin/jq '
      del(
        .services.youtube,
        .services.reddit,
        .services.tiktok,
        .services.instagram,
        .services.imgur,
        .services.medium,
        .services.quora,
        .services.pinterest,
        .services.imdb,
        .services.twitch,
        .services.search,
        .services.translate,
        .services.maps,
        .services.stackOverflow,
        .services.wikipedia,
        .services.bluesky
      ) |
      .services.twitter.options.enabled = true |
      .services.fandom.options.enabled = true
    ' "$out/config.json" > "$out/config.json.tmp"
    mv "$out/config.json.tmp" "$out/config.json"

    ${jq}/bin/jq '.version = "3.4.0.5"' "$out/manifest.json" > "$out/manifest.json.tmp"
    mv "$out/manifest.json.tmp" "$out/manifest.json"

    substituteInPlace "$out/assets/javascripts/services.js" \
      --replace-fail 'nitter: ["https://nitter.privacydev.net"]' 'nitter: ["https://nitter.meowing.monster"]' \
      --replace-fail \
      '    browser.storage.local.clear(() => browser.storage.local.set({ options }, () => resolve()))' \
      '    options.fandom.enabled = true
    // Migrate former defaults on update without overriding custom instances.
    options.nitter = options.nitter.map(instance =>
      ["https://twitterviewer.net", "https://nitter.privacydev.net"].includes(instance)
        ? defaults.nitter[0] : instance)
    browser.storage.local.clear(() => browser.storage.local.set({ options }, () => resolve()))'
  '';

  heliumWithExtensions = writeShellScriptBin "helium" ''
    exec ${heliumPkg}/bin/helium \
      --load-extension=${clearUrls},${libRedirect} \
      "$@"
  '';
in
  heliumWithExtensions
