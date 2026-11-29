{ ... }:

# ══ Desktop integration: Wayland env vars, Electron flags, autostart ═════════
# Shared by Plasma and Hyprland. Hyprland-only things are in home/hyprland.nix.

{
  # Wayland for Chromium/Electron apps; GTK file dialogs through the portal
  home.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    GTK_USE_PORTAL = "1";
  };

  # Electron apps that read ~/.config/electron-flags.conf
  xdg.configFile."electron-flags.conf".text = ''
    --enable-features=UseOzonePlatform
    --ozone-platform=wayland
  '';

  # Hide nm-applet's XDG autostart (no tray icon at login)
  xdg.configFile."autostart/nm-applet.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Hidden=true
  '';
}
