{ pkgs, inputs, ... }:

{
  programs.firefox.enable = true;

  programs.helium-browser = {
    enable = true;
    package = null; # installed & wrapped with flags by Home Manager
    policies = import ../../modules/helium-policies.nix;
  };

  environment.systemPackages = [
    (pkgs.wrapFirefox inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.zen-browser-unwrapped {
      pname = "zen-browser";
      extraPolicies = import ../../modules/zen-policies.nix;
    })
  ];
}
