{ desktopDot, ... }:

{
  xdg.configFile."wlogout" = {
    source = desktopDot "wlogout";
    force = true;
  };
}
