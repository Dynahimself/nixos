{ desktopDot, ... }:

{
  xdg.configFile."rofi" = {
    source = desktopDot "rofi";
    force = true;
  };
}
