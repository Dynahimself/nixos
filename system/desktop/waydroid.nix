{ pkgs, ... }:

{
  virtualisation.waydroid.enable = true;
  virtualisation.waydroid.package = pkgs.waydroid-nftables;

  programs.kinling.enable = true;
}
