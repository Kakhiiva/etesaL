{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  wrapGAppsHook3,
  glib,
  gsettings-desktop-schemas,
  gtk3,
  libepoxy,
  libx11,
  xdg-utils,
}:
let
  source = lib.importJSON ./source.json;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "etesaL";
  inherit (source) version;

  src = fetchurl {
    url = "https://github.com/${source.owner}/${source.repo}/releases/download/v${finalAttrs.version}/etesaL-${finalAttrs.version}-linux-x64.tar.gz";
    inherit (source) hash;
  };

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    wrapGAppsHook3
  ];

  buildInputs = [
    gsettings-desktop-schemas
    gtk3
    libepoxy
    libx11
    stdenv.cc.cc.lib
  ];

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/etesaL $out/bin
    cp -r . $out/lib/etesaL
    ln -s $out/lib/etesaL/etesaL $out/bin/etesaL
    for name in etesaL com.etesaL.etesaL; do
      install -Dm644 data/flutter_assets/assets/icon.png \
        $out/share/icons/hicolor/256x256/apps/$name.png
    done
    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix PATH : /run/wrappers/bin
      --suffix PATH : ${
        lib.makeBinPath [
          glib
          xdg-utils
        ]
      }
    )
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "etesaL";
      desktopName = "EtesaL";
      comment = "etesaL proxy/VPN client";
      exec = "etesaL %u";
      icon = "etesaL";
      categories = [ "Network" ];
      mimeTypes = [
        "x-scheme-handler/etesal"
        "x-scheme-handler/keqdis"
      ];
      startupWMClass = "com.etesaL.etesaL";
    })
    (makeDesktopItem {
      name = "com.etesaL.etesaL";
      desktopName = "EtesaL";
      exec = "etesaL %u";
      icon = "etesaL";
      noDisplay = true;
    })
  ];

  meta = {
    description = "Proxy/VPN client on Xray-core and mihomo";
    homepage = "https://github.com/${source.owner}/${source.repo}";
    changelog = "https://github.com/${source.owner}/${source.repo}/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      agpl3Only
      gpl3Only
      mpl20
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "etesaL";
    platforms = [ "x86_64-linux" ];
  };
})
