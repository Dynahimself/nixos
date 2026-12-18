{ config, lib, osConfig, pkgs, ... }:

let
  desktop = osConfig.networking.hostName == "desktop";
in
{
  gtk = {
    enable = true;
    theme = if desktop then {
      name = "Catppuccin-GTK-Mauve-Dark";
      package = pkgs.magnetic-catppuccin-gtk.override { accent = [ "mauve" ]; };
    } else {
      name = "Catppuccin-Mocha-Mauve";
      package = pkgs.magnetic-catppuccin-gtk;
    };
    gtk4.theme = config.gtk.theme;
    font = {
      name = if desktop then "Noto Sans" else "JetBrains Mono";
      size = 11;
    };
  };

  dconf.settings."org/gnome/desktop/interface" = lib.mkIf desktop {
    color-scheme = "prefer-dark";
    monospace-font-name = "JetBrainsMono Nerd Font 11";
  };

  xdg.configFile."gtk-3.0/settings.ini".force = true;
  xdg.configFile."gtk-4.0/settings.ini".force = true;

  home.activation = {
    copyGtkConfig = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
      rm -rf $HOME/.gtkrc-2.0
    '';
  };
}
