{ desktopDot, ... }:

{
  xdg.configFile."swaync" = {
    source = desktopDot "swaync";
    force = true;
  };
}
