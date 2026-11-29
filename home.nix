{ ... }:

# ══ Home Manager entry for mirkolouis (index) ════════════════════════════════
# Everything for the user environment lives in home/. This file only says who
# the user is and where each topic lives. README.md → "Where do I change…?"
# maps common tasks to the exact file.

{
  imports = [
    # ── Everyday ───────────────────────────────────────────────────────────
    ./home/shell.nix          # fish, nixos-update/upgrade/…, aliases, PATH
    ./home/dev.nix            # git, gh, python3 (git hook), nix.conf, bun
    ./home/terminal.nix       # kitty (+ terminfo), fastfetch
    ./home/databases.nix      # fish wrappers: mysql, mongodb, redis, cassandra, neo4j

    # ── Look & desktop (Plasma + Hyprland) ─────────────────────────────────
    ./home/theming.nix        # GTK theme, icons, dark mode
    ./home/notifications.nix  # dunst, udiskie
    ./home/desktop.nix        # Wayland env vars, Electron flags, autostart

    # ── Hyprland session ───────────────────────────────────────────────────
    ./home/scripts.nix        # helper scripts (cheatsheet, wallpicker, …) → home/scripts/*.sh
    ./home/hyprland.nix       # compositor, keybinds, monitors, hypridle, cliphist, wlogout, services
    ./home/ashell.nix         # status bar
    ./home/rofi.nix           # launcher + themes
    ./home/wallust.nix        # wallpaper → colors
  ];

  # Shared Dracula palette + fonts (home/theme.nix), available to every home
  # module as `palette`
  _module.args.palette = import ./home/theme.nix;

  # ── Identity ─────────────────────────────────────────────────────────────
  home.username = "mirkolouis";
  home.homeDirectory = "/home/mirkolouis";
  home.stateVersion = "24.05";  # first HM release used here; don't change
  programs.home-manager.enable = true;
}
