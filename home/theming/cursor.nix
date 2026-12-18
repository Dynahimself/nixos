{ osConfig, pkgs, ... }:

{
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    package = pkgs.catppuccin-cursors.mochaDark;
    name = if osConfig.networking.hostName == "desktop" then "catppuccin-mocha-dark-cursors" else "Catppuccin-Mocha-Dark-Cursors";
    size = 24;
  };
}
