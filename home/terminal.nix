{ lib, pkgs, palette, ... }:

# ══ Terminal: kitty, its terminfo, fastfetch ═════════════════════════════════

{
  programs.kitty = {
    enable = true;
    font = {
      name = palette.font.mono;
      size = 12;
    };
    settings = {
      shell = "fish";
      # Cursor Customization
      cursor_trail = 3;
      cursor_trail_decay = "0.1 0.2";
      cursor_trail_start_threshold = 2;

      # Window Layout & QOL
      confirm_os_window_close = 0;
      window_padding_width = 8;
      remember_window_size = "no";
      initial_window_width = 1280;
      initial_window_height = 720;
      enable_audio_bell = "no";

      # Performance & Scrolling
      touch_scroll_multiplier = "1.0";
      wheel_scroll_multiplier = "5.0";
      sync_to_monitor = "yes";

      # Dracula Theme Configuration (colors from home/theme.nix)
      foreground = "#${palette.fg}";
      background = "#${palette.bg}";
      selection_foreground = "#${palette.white}";
      selection_background = "#${palette.currentLine}";
      url_color = "#${palette.cyan}";

      color0  = "#${palette.black}";
      color8  = "#${palette.comment}";
      color1  = "#${palette.red}";
      color9  = "#${palette.brightRed}";
      color2  = "#${palette.green}";
      color10 = "#${palette.brightGreen}";
      color3  = "#${palette.yellow}";
      color11 = "#${palette.brightYellow}";
      color4  = "#${palette.purple}";
      color12 = "#${palette.brightPurple}";
      color5  = "#${palette.pink}";
      color13 = "#${palette.brightPink}";
      color6  = "#${palette.cyan}";
      color14 = "#${palette.brightCyan}";
      color7  = "#${palette.fg}";
      color15 = "#${palette.white}";

      cursor = "#${palette.fg}";
      cursor_text_color = "background";

      active_tab_foreground = "#${palette.bg}";
      active_tab_background = "#${palette.fg}";
      inactive_tab_foreground = "#${palette.bg}";
      inactive_tab_background = "#${palette.comment}";

      mark1_foreground = "#${palette.bg}";
      mark1_background = "#${palette.red}";

      active_border_color = "#${palette.fg}";
      inactive_border_color = "#${palette.comment}";

      # Remote control socket (used by `changetheme` to recolor live windows)
      allow_remote_control = "socket-only";
      listen_on = "unix:/tmp/kitty-{kitty_pid}.sock";
    };
  };

  # Install kitty's terminfo into ~/.terminfo so programs inside the
  # distrobox (which can't see the Nix store's terminfo) recognize xterm-kitty
  home.activation.kittyTerminfo = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p $HOME/.terminfo/x
    run install -m644 ${pkgs.kitty.terminfo}/share/terminfo/x/xterm-kitty \
    $HOME/.terminfo/x/xterm-kitty
  '';

  # ── fastfetch ────────────────────────────────────────────────────────────
  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        # Braille-art logo kept in the repo root (frover.txt); copied into the
        # Nix store, so it can't go missing or drift from the commit
        source = "${../frover.txt}";
        type = "file";
        padding = {
          top = 2;
          left = 2;
        };
      };
      modules = [
        "title"
        "separator"
        "os"
        "host"
        "kernel"
        "uptime"
        "packages"
        "shell"
        "display"
        "de"
        "wm"
        "wmtheme"
        "theme"
        "icons"
        "font"
        "cursor"
        "terminal"
        "terminalfont"
        "cpu"
        "gpu"
        "memory"
        "swap"
        "disk"
        "localip"
        "locale"
        "break"
        "colors"
      ];
    };
  };
}
