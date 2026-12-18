{ desktopDot, ... }:

{
  xdg.configFile."hypr" = {
    source = desktopDot "hypr";
    force = true;
  };
}
