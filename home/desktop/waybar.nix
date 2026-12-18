{ desktopDot, ... }:

{
  xdg.configFile."waybar" = {
    source = desktopDot "waybar";
    force = true;
  };
}
