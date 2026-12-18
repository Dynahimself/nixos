{ osConfig, pkgs, ... }:

let
  desktop = osConfig.networking.hostName == "desktop";
in
{
  programs.ghostty = {
    enable = true;
    package = pkgs.ghostty;
    settings = {
      font-family = "JetBrainsMono Nerd Font";
      font-size = 13;
      font-thicken = true;
      cursor-style = "bar";
      cursor-style-blink = false;
      window-padding-x = if desktop then 16 else 10;
      window-padding-y = if desktop then 12 else 10;
      window-padding-balance = true;
      window-decoration = false;
      background-opacity = if desktop then 0.9 else 0.78;
      mouse-hide-while-typing = true;
      copy-on-select = "clipboard";
      clipboard-read = "allow";
      clipboard-write = "allow";
      shell-integration = "detect";
      confirm-close-surface = false;
      gtk-single-instance = true;
      unfocused-split-opacity = if desktop then 0.94 else 0.88;
      keybind = [
        "ctrl+shift+c=copy_to_clipboard"
        "ctrl+shift+v=paste_from_clipboard"
        "ctrl+shift+t=new_tab"
        "ctrl+shift+w=close_surface"
        "ctrl+tab=next_tab"
        "ctrl+shift+tab=previous_tab"
        "ctrl+plus=increase_font_size:1"
        "ctrl+minus=decrease_font_size:1"
        "ctrl+0=reset_font_size"
        "alt+shift+v=new_split:right"
        "alt+shift+s=new_split:down"
        "ctrl+shift+z=toggle_split_zoom"
        "ctrl+shift+n=goto_split:left"
        "ctrl+shift+e=goto_split:bottom"
        "ctrl+shift+i=goto_split:top"
        "ctrl+shift+o=goto_split:right"
      ];
    } // (if desktop then {
      background-blur = 20;
      scrollback-limit-bytes = 100000;
      cursor-color = "#cba6f7";
      split-divider-color = "#45475a";
      window-title-font-family = "Noto Sans";
    } else {
      background-blur-radius = 20;
      scrollback-limit = 100000;
    });
  };
}
