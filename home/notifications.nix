{ palette, ... }:

# ══ Notifications: dunst, udiskie (removable-drive popups) ═══════════════════

{
  services.dunst = {
    enable = true;
    settings = {
      global = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.purple}";
        separator_color = "frame";
        separator_height = 11;
        font = "${palette.font.mono} 12";
        fullscreen = "pushback";
        follow = "keyboard";
      };

      urgency_low = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.green}";
        highlight = "#${palette.green}";
        timeout = 4;
      };

      urgency_normal = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.yellow}";
        highlight = "#${palette.yellow}";
        timeout = 6;
      };

      urgency_critical = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.red}";
        highlight = "#${palette.red}";
        timeout = 0;
      };
    };
  };

  services.udiskie = {
    enable = true;
    notify = true;      # Enables notify-send popups through Dunst
    automount = true;   # Automatically mounts the drive so it appears in Nautilus instantly
    tray = "never";
  };
}
