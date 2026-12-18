{ config, osConfig, ... }:

let
  # The desktop's existing out-of-store links remain live. Keep the laptop's
  # original shell surfaces separate when both hosts use this checkout.
  root = "/etc/nixos/dotfiles";
  profile = if osConfig.networking.hostName == "desktop" then root else "${root}/laptop";
in
{
  _module.args.desktopDot = name: config.lib.file.mkOutOfStoreSymlink "${profile}/${name}";

  imports = [
    ./hyprland.nix
    ./waybar.nix
    ./rofi.nix
    ./swaync.nix
    ./swayosd.nix
    ./wlogout.nix
    ./backgrounds.nix
  ];
}
