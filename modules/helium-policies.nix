{
  PasswordManagerEnabled = false;
  AutofillAddressEnabled = false;
  AutofillCreditCardEnabled = false;
  BrowserSignin = 0;
  DefaultBrowserSettingEnabled = false;
  MetricsReportingEnabled = false;
  PromotionalTabsEnabled = false;
  ShowHomeButton = true;
  HomepageLocation = "http://100.68.54.112:8210";
  HomepageIsNewTabPage = false;
  RestoreOnStartup = 1;
  BrowserThemeColor = "#1e1e2e";

  DefaultSearchProviderEnabled = true;
  DefaultSearchProviderName = "DuckDuckGo";
  DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
  DefaultSearchProviderSuggestURL = "https://duckduckgo.com/ac/?q={searchTerms}&type=list";

  ExtensionSettings = {
    "*" = {
      installation_mode = "allowed";
    };
    "nngceckbapebfimnlniiiahkandclblb" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "bkkmolkhemgaeaeggcmfbghljjjoofoh" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "mnjggcdmjocbbbhaepdhchncahnbgone" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "eimadpbcbfnmbkopoojfekhnkhdbieeh" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "hfjbmagddngcpeloejdejnfgbamkjaeg" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "clngdbkpkpeebahjckkjfobafhncgmne" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "jinjaccalgkegednnccohejagnlnfdag" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "oldceeleldhonbafppcapldpdifcinji" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "lnjaiaapbakfhlbjenjkhffcdpoompki" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "eninkmbmgkpkcelmohdlgldafpkfpnaf" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
    "nglaklhklhcoonedhgnpgddginnjdadi" = {
      installation_mode = "normal_installed";
      update_url = "https://clients2.google.com/service/update2/crx";
    };
  };

  "3rdparty" = {
    extensions = {
      "nngceckbapebfimnlniiiahkandclblb" = {
        environment = {
          base = "https://raspberrypi.tail02e1af.ts.net:8443";
        };
      };
    };
  };

  SiteSearchSettings = [
    {
      name = "NixOS Packages";
      shortcut = "nix";
      url = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";
      featured = true;
      allow_user_override = true;
    }
    {
      name = "NixOS Options";
      shortcut = "no";
      url = "https://search.nixos.org/options?channel=unstable&query={searchTerms}";
      featured = true;
      allow_user_override = true;
    }
    {
      name = "GitHub";
      shortcut = "gh";
      url = "https://github.com/search?q={searchTerms}";
      featured = true;
      allow_user_override = true;
    }
    {
      name = "Home Manager Options";
      shortcut = "hm";
      url = "https://home-manager-options.extranix.com/?query={searchTerms}";
      allow_user_override = true;
    }
    {
      name = "Nixvim Options";
      shortcut = "nv";
      url = "https://nix-community.github.io/nixvim/?search={searchTerms}";
      allow_user_override = true;
    }
    {
      name = "MDN Web Docs";
      shortcut = "mdn";
      url = "https://developer.mozilla.org/en-US/search?q={searchTerms}";
      allow_user_override = true;
    }
    {
      name = ".NET / C# Docs";
      shortcut = "cs";
      url = "https://learn.microsoft.com/en-us/search/?terms={searchTerms}";
      allow_user_override = true;
    }
    {
      name = "Arch Wiki";
      shortcut = "aw";
      url = "https://wiki.archlinux.org/index.php?search={searchTerms}";
      allow_user_override = true;
    }
    {
      name = "YouTube";
      shortcut = "yt";
      url = "https://www.youtube.com/results?search_query={searchTerms}";
      allow_user_override = true;
    }
    {
      name = "Reddit";
      shortcut = "rd";
      url = "https://www.reddit.com/search/?q={searchTerms}";
      allow_user_override = true;
    }
  ];
}
