# ══ Monitor rules ════════════════════════════════════════════════════════════
# One source of truth for hl.monitor rules: home/hyprland.nix loads them at
# startup, and the `displaymenu` script (SUPER + P) re-applies them live
# when switching between extend / duplicate / single-screen.
{
  # Built-in laptop panel
  laptop = {
    output   = "eDP-1";
    mode     = "1920x1080@144.00";
    position = "1920x0";
    scale    = 1.2;
  };

  # Home monitor, matched by its EDID description rather than the HDMI port,
  # so other displays on the same port don't inherit its 180 Hz mode
  home = {
    output   = "desc:Samsung Electric Company LS24DG30X H8CY100078";
    mode     = "1920x1080@180.00";
    position = "0x0";
    scale    = 1;
  };

  # Fallback for any other display (school TVs, projectors): its own native
  # mode, placed next to the existing screens (extend)
  fallback = {
    output   = "";
    mode     = "preferred";
    position = "auto";
    scale    = 1;
  };
}
