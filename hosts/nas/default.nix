# TerraMaster F2-425 — headless media/storage server profile
{ config, pkgs, lib, ... }:

{
  imports = [
    ../../system/server
    ./hardware-configuration.nix
    ../../modules/srvlaunch.nix
    ./services
  ];

  system.stateVersion = "25.05";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nas";
  networking.useDHCP = true;
  # public resolvers: qbittorrent's DNS gets marked into the tunnel (LAN resolver unreachable there)
  networking.nameservers = [ "1.1.1.1" "9.9.9.9" ];

  boot.kernelModules = [ "coretemp" ];

  services.tailscale.enable = true;
  services.smartd.enable = true;
  virtualisation.docker.enable = true;
  virtualisation.docker.autoPrune.enable = true;

  # ---- memory & agent ops ----
  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };
  security.sudo.wheelNeedsPassword = false;

  # Merged with system/server (git, vim, htop, curl, wget, tmux)
  environment.systemPackages = with pkgs; [
    btop smartmontools lm_sensors ethtool
    python3 nodejs jq ripgrep fd rsync sqlite file p7zip
    ncdu dust pv dnsutils socat tree zstd shellcheck
  ];

  networking.firewall.enable = false; # LAN + tailscale only; panel on 8300
}
