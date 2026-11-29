{ config, pkgs, ... }:

# ══ Theming: GTK theme, icons, dark mode ═════════════════════════════════════
# Colors used by kitty, dunst, Hyprland, ashell and rofi live in home/theme.nix.

{
  # Dark mode for GTK/libadwaita apps
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  gtk = {
    enable = true;
    theme = {
      name = "Dracula";
      package = pkgs.dracula-theme;
    };
    # Local copy in ~/.local/share/icons (not packaged)
    iconTheme = {
      name = "dracula-icons-main";
    };
    gtk2.force = true;
    gtk4.theme = config.gtk.theme;
  };

  # Force Home Manager to overwrite GTK files modified by KDE Plasma
  xdg.configFile."gtk-3.0/settings.ini".force = true;
  xdg.configFile."gtk-4.0/settings.ini".force = true;
}
