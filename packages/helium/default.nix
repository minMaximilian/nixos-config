{
  appimageTools,
  fetchurl,
  fetchzip,
  runCommand,
  jq,
  python3,
  writeShellScriptBin,
}: let
  heliumPkg = appimageTools.wrapType2 rec {
    pname = "helium";
    version = "0.22.7.1";

    src = fetchurl {
      url = "https://github.com/imputnet/helium-linux/releases/download/${version}/${pname}-${version}-x86_64.AppImage";
      hash = "sha256-3j75w3LG5p3eQM7SW8eG/z0/HmMDjElBF4wHDYqscD8=";
    };

    extraInstallCommands = let
      contents = appimageTools.extract {inherit pname version src;};
    in ''
      install -m 444 -D ${contents}/${pname}.desktop -t $out/share/applications
      cp -r ${contents}/usr/share/icons $out/share
    '';
  };

  clearUrlsSource = fetchurl {
    url = "https://github.com/ClearURLs/Addon/releases/download/1.28.0/clearurls.crx";
    hash = "sha256-qwRgcPpN2UFno//Q0KE1j6oge+QAN/iHIS7+1+NzpmY=";
  };

  clearUrls = runCommand "clearurls-1.28.0-configured" {nativeBuildInputs = [python3];} ''
    # zipfile can read the ZIP payload after the CRX header.
    python3 -m zipfile -e ${clearUrlsSource} "$out"
    substituteInPlace "$out/clearurls.js" \
      --replace-fail \
      "let rules = getOrDefault(data.providers[prvKeys[p]], 'rules', []);" \
      "let rules = getOrDefault(data.providers[prvKeys[p]], 'rules', []); if (prvKeys[p] === 'instagram') rules.push('igsi');"
    # Preserve the previous default: remove referral and affiliate parameters.
    substituteInPlace "$out/core_js/storage.js" \
      --replace-fail 'storage.referralMarketing = true;' 'storage.referralMarketing = false;'
  '';

  libRedirectSource = fetchzip {
    url = "https://github.com/libredirect/browser_extension/releases/download/v3.5.1/libredirect-3.5.1.zip";
    hash = "sha256-EH7cDb9unmJ+Pkrdbg+dUyFtdJ+tv9zkbVPxySpzVEo=";
    stripRoot = false;
  };

  libRedirect = runCommand "libredirect-3.5.1-configured" {nativeBuildInputs = [jq];} ''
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
      .services.twitter.options.frontend = "nitter" |
      .services.fandom.options.enabled = true
    ' "$out/config.json" > "$out/config.json.tmp"
    mv "$out/config.json.tmp" "$out/config.json"

    ${jq}/bin/jq '.version = "3.5.1.2"' "$out/manifest.json" > "$out/manifest.json.tmp"
    mv "$out/manifest.json.tmp" "$out/manifest.json"

    substituteInPlace "$out/assets/javascripts/services.js" \
      --replace-fail 'nitter: ["https://nitter.privacydev.net"]' 'nitter: ["https://ruf.st"]' \
      --replace-fail \
      '    browser.storage.local.clear(() => browser.storage.local.set({ options }, () => resolve()))' \
      '    options.fandom.enabled = true
    // Migrate former defaults on update without overriding custom instances.
    options.nitter = options.nitter.map(instance =>
      ["https://twitterviewer.net", "https://nitter.privacydev.net", "https://nitter.meowing.monster"].includes(instance)
        ? defaults.nitter[0] : instance)
    browser.storage.local.clear(() => browser.storage.local.set({ options }, () => resolve()))'

    # Chromium reports --load-extension version changes as "install" without a
    # previousVersion, so the upstream "update" branch never migrates options.
    substituteInPlace "$out/pages/background/background.js" \
      --replace-fail \
      '        await servicesHelper.initDefaults()
          }' \
      '        await servicesHelper.initDefaults()
          } else {
            await servicesHelper.processUpdate()
          }'
  '';

  heliumWithExtensions = writeShellScriptBin "helium" ''
    exec ${heliumPkg}/bin/helium \
      --load-extension=${clearUrls},${libRedirect} \
      "$@"
  '';
in
  heliumWithExtensions
