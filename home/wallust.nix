{ ... }:

# ══ wallust (palette from wallpaper) ═════════════════════════════════════════
# `changetheme` runs wallust on the chosen wallpaper; the templates below
# write the colors it then applies to Hyprland borders and kitty.

{
  programs.wallust = {
    enable = true;
    settings = {
      backend        = "fastresize";  # how the image is parsed
      color_space    = "lab";         # space used to pick prominent colors
      palette        = "dark16";      # scheme built from those colors
      check_contrast = true;          # keep text readable on the background

      templates = {
        bash  = { template = "colors.sh";         target = "~/.cache/wallust/colors.sh"; };
        kitty = { template = "colors-kitty.conf"; target = "~/.cache/wallust/colors-kitty.conf"; };
      };
    };
  };

  # ── Templates (relative to ~/.config/wallust/templates) ──────────────────
  # colors.sh is sourced by `changetheme` (color6 = active border; the
  # inactive border is a fixed palette color, see scripts.nix)
  xdg.configFile."wallust/templates/colors.sh".text = ''
    background="{{background}}"
    foreground="{{foreground}}"
    color6="{{color6}}"
    color8="{{color8}}"
  '';

  # Applied to every running kitty via `kitty @ set-colors`
  xdg.configFile."wallust/templates/colors-kitty.conf".text = ''
    foreground         {{foreground}}
    background         {{background}}
    cursor             {{cursor}}
    color0             {{color0}}
    color1             {{color1}}
    color2             {{color2}}
    color3             {{color3}}
    color4             {{color4}}
    color5             {{color5}}
    color6             {{color6}}
    color7             {{color7}}
    color8             {{color8}}
    color9             {{color9}}
    color10            {{color10}}
    color11            {{color11}}
    color12            {{color12}}
    color13            {{color13}}
    color14            {{color14}}
    color15            {{color15}}
    active_border_color {{color6}}
  '';
}
