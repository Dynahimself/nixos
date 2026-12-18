{ desktopDot, ... }:

{
  xdg.configFile."swayosd" = {
    source = desktopDot "swayosd";
    force = true;
  };
}
