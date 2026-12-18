{ lib, osConfig, ... }:

{
  programs.kitty = {
    enable = true;
    settings = {
      font_size = "12";
      enable_audio_bell = false;
    } // lib.optionalAttrs (osConfig.networking.hostName == "desktop") {
      font_family = "JetBrainsMono Nerd Font";
      background_opacity = "0.90";
      window_padding_width = "9 12";
      cursor_shape = "beam";
      cursor = "#cba6f7";
      tab_bar_style = "separator";
      tab_separator = ''"  "'';
      tab_title_template = ''" {title} "'';
      tab_bar_min_tabs = 2;
      active_tab_font_style = "bold";
      inactive_tab_font_style = "normal";
      inactive_border_color = "#45475a";
      active_border_color = "#cba6f7";
    };
  };
}
