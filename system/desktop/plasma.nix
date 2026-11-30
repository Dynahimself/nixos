{ ... }:

{
  services.desktopManager.plasma6.enable = true;

  # Neutralize kde-gtk-config (in Plasma 6's requiredPackages, so
  # environment.plasma6.excludePackages cannot drop it): when Dolphin
  # D-Bus-activates kded6 under Hyprland, gtkconfig broadcasts
  # colorreload-gtk-module over org.gtk.Settings, fails to persist it to
  # Home Manager's read-only gtk-3.0/settings.ini symlink, causing GTK3 to
  # dlclose the module while its GFileMonitor on colors.css is still armed,
  # then writes colors.css 200ms later and segfaults every GTK3 app.
  nixpkgs.overlays = [
    (final: prev: {
      kdePackages = prev.kdePackages.overrideScope (_: _: {
        kde-gtk-config = final.emptyDirectory;
      });
    })
  ];

  # Disable power-profiles-daemon (conflicts with TLP on laptop)
  services.power-profiles-daemon.enable = false;
}
