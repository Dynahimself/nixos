{ ... }:

{
  imports = [
    ./locale.nix
    ./nix.nix
    ./users.nix
    ./languagetool.nix
    ./pki.nix
  ];

  system.stateVersion = "25.11";
}
