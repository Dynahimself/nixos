{ lib, osConfig, pkgs, ... }:

let
  desktop = osConfig.networking.hostName == "desktop";
  qtct = {
    Appearance = {
      style = "kvantum";
      icon_theme = "Papirus-Dark";
    };
    Fonts = {
      general = ''"Noto Sans,11"'';
      fixed = ''"JetBrainsMono Nerd Font,11"'';
    };
  };
in
{
  # qt5ct and qt6ct select Kvantum. A second QT_STYLE_OVERRIDE makes
  # both tools warn that the appearance cannot be configured.
  catppuccin.kvantum.assertStyle = lib.mkIf desktop false;

  qt = {
    enable = true;
    platformTheme.name = "qtct";
    style = if desktop then {
      package = [
        pkgs.libsForQt5.qtstyleplugin-kvantum
        pkgs.qt6Packages.qtstyleplugin-kvantum
      ];
    } else {
      name = "kvantum";
    };
  } // lib.optionalAttrs desktop {
    qt5ctSettings = qtct;
    qt6ctSettings = qtct;
  };

  xdg.configFile."kdeglobals" = {
    source = ../../dotfiles/configs/kdeglobals;
    force = true;
  };
}
