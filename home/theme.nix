# ══ Shared palette (Dracula) ═════════════════════════════════════════════════
# One source of truth for colors and fonts across Hyprland, ashell, rofi,
# kitty, dunst and the helper scripts. Hex values are stored WITHOUT '#';
# each consumer adds '#' or 'rgb()' as its format needs.
{
  # ── Dracula base colors ──────────────────────────────────────────────────
  bg          = "282a36";
  currentLine = "44475a";
  fg          = "f8f8f2";
  comment     = "6272a4";
  cyan        = "8be9fd";
  green       = "50fa7b";
  orange      = "ffb86c";
  pink        = "ff79c6";
  purple      = "bd93f9";
  red         = "ff5555";
  yellow      = "f1fa8c";
  white       = "ffffff";
  cccccc      = "cccccc";

  # ── Extra shades (kitty bright ANSI colors, ashell primary) ──────────────
  black         = "21222c";
  brightRed     = "ff6e6e";
  brightGreen   = "69ff94";
  brightYellow  = "ffffa5";
  brightPurple  = "d6acff";
  brightPink    = "ff92df";
  brightCyan    = "a4ffff";
  ashellPrimary = "353847";

  # ── Fonts ────────────────────────────────────────────────────────────────
  font = {
    mono = "Inconsolata Nerd Font Mono";
    ui   = "Inconsolata Nerd Font";
  };
}
