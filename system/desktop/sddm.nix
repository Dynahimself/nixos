{ config, lib, ... }:

{
  catppuccin.sddm = {
    enable = true;
    flavor = "mocha";
  } // lib.optionalAttrs (config.networking.hostName == "desktop") {
    accent = "mauve";
    background = ../../dotfiles/backgrounds/main.png;
    loginBackground = true;
    font = "Noto Sans";
    fontSize = "11";
  };

  services.displayManager.sddm.enable = true;
  services.displayManager.sddm.wayland.enable = false;
  services.displayManager.sddm.settings.General.InputMethod = "";
}
