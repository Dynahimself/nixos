{ config, lib, pkgs, ... }:

let
  piCaddyCa = ../../modules/pi-caddy-ca.crt;
in
{
  programs.helium-browser = {
    enable = true;
    setAsDefaultBrowser = false;
    crashReporting = "disabled";

    commandLineArgs = [
      "--ozone-platform-hint=auto"
      "--enable-features=WaylandWindowDecorations,VaapiVideoDecodeLinuxGL,WebRTCPipeWireCapturer"
      "--enable-gpu-rasterization"
      "--enable-zero-copy"
      "--no-default-browser-check"
    ];

    # All 11 Chrome Web Store IDs verified via CRX manifest
    # (uBlock Origin is built into Helium by default)
    extensions = [
      { id = "nngceckbapebfimnlniiiahkandclblb"; } # Bitwarden Password Manager
      { id = "bkkmolkhemgaeaeggcmfbghljjjoofoh"; } # Catppuccin Chrome Theme - Mocha
      { id = "mnjggcdmjocbbbhaepdhchncahnbgone"; } # SponsorBlock for YouTube
      { id = "eimadpbcbfnmbkopoojfekhnkhdbieeh"; } # Dark Reader
      { id = "hfjbmagddngcpeloejdejnfgbamkjaeg"; } # Vimium C - All by Keyboard
      { id = "clngdbkpkpeebahjckkjfobafhncgmne"; } # Stylus
      { id = "jinjaccalgkegednnccohejagnlnfdag"; } # Violentmonkey
      { id = "oldceeleldhonbafppcapldpdifcinji"; } # LanguageTool
      { id = "lnjaiaapbakfhlbjenjkhffcdpoompki"; } # Catppuccin for Web File Explorer Icons
      { id = "eninkmbmgkpkcelmohdlgldafpkfpnaf"; } # Reddit Untranslate
      { id = "nglaklhklhcoonedhgnpgddginnjdadi"; } # ActivityWatch Web Watcher
    ];

    profiles.default = {
      preferenceMode = "seed";

      appearance = {
        layout = "vertical";
        verticalTabsRight = false;
        zenMode = false;
        centeredLocationBar = true;
        roundedFrame = true;
      };

      behavior = {
        newTabNextToActive = true;
        mruTabCycling = true;
        copyPageUrlShortcut = true;
        verticalCollapseShortcut = true;
      };

      privacy = {
        noise = true;
        globalPrivacyControl = true;
      };

      services = {
        enable = true;
        bangs = true;
        # Use direct Chrome Web Store URL for declared extensions so they install immediately
        extensionProxy = false;
        ublockAssets = true;
        browserUpdates = false;
      };

      settings = {
        homepage = "http://100.68.54.112:8210";
        homepage_is_newtabpage = false;
        browser = {
          show_home_button = true;
          theme.color_scheme2 = 2;
        };
        bookmark_bar.show_on_all_tabs = false;
        session.restore_on_startup = 1;
        spellcheck.use_spelling_service = false;
        devtools.preferences.uiTheme = "\"dark\"";
      };
    };
  };

  # Ensure Chromium/Helium NSS trust store (~/.pki/nssdb) trusts Pi's Caddy CA for Vaultwarden
  home.activation.trustPiCaddyCaNss = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    nssdb="$HOME/.pki/nssdb"
    mkdir -p "$nssdb"
    if [ ! -f "$nssdb/cert9.db" ]; then
      ${pkgs.nssTools}/bin/certutil -d "sql:$nssdb" -N --empty-password
    fi
    ${pkgs.nssTools}/bin/certutil -d "sql:$nssdb" -D -n "Pi Homelab Caddy CA" 2>/dev/null || true
    ${pkgs.nssTools}/bin/certutil -d "sql:$nssdb" -A -n "Pi Homelab Caddy CA" -t "C,," -i "${piCaddyCa}"
  '';
}
