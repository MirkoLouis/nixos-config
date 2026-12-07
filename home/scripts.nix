{ config, lib, pkgs, osConfig, palette, ... }:

# ══ Hyprland helper scripts ══════════════════════════════════════════════════
# Each script's source lives in ./scripts/<name>.sh. It is packaged with
# writeShellApplication (strict mode + shellcheck at build time), and
# Nix-only values (store paths, palette colors, home paths) are injected as
# a `readonly` preamble. Other home modules get the packages through the
# `scripts` module argument.

let
  home = config.home.homeDirectory;

  # hyprctl must match the running compositor, so use the NixOS package
  hyprland = osConfig.programs.hyprland.package;

  # Render { KEY = "value"; } as `readonly KEY='value'` lines
  preamble = vars:
    lib.concatStrings (lib.mapAttrsToList
      (key: value: "readonly ${key}=${lib.escapeShellArg value}\n")
      vars);

  # Package ./scripts/<name>.sh with its runtime deps and preamble
  mkScript = { name, runtimeInputs, vars ? { } }:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = preamble vars + builtins.readFile (./scripts + "/${name}.sh");
    };

  # Shared hl.monitor rules (also loaded by home/hyprland.nix)
  monitors = import ./monitors.nix;

  # Nix attrset → single-line Lua table literal
  toLuaLine = lib.generators.toLua { multiline = false; };

  # Palette colors the cheatsheet uses, as COLOR_<NAME> variables
  cheatsheetColors = {
    COLOR_BG           = palette.bg;
    COLOR_COMMENT      = palette.comment;
    COLOR_CURRENT_LINE = palette.currentLine;
    COLOR_CYAN         = palette.cyan;
    COLOR_FG           = palette.fg;
    COLOR_GREEN        = palette.green;
    COLOR_ORANGE       = palette.orange;
    COLOR_PINK         = palette.pink;
    COLOR_PURPLE       = palette.purple;
    COLOR_RED          = palette.red;
    COLOR_YELLOW       = palette.yellow;
  };

  # ── The scripts ──────────────────────────────────────────────────────────
  scripts = rec {
    layoutswitch = mkScript {
      name = "layoutswitch";
      runtimeInputs = [ hyprland pkgs.jq pkgs.libnotify ];
    };

    smartFocus = mkScript {
      name = "smart-focus";
      runtimeInputs = [ hyprland pkgs.jq ];
    };

    changetheme = mkScript {
      name = "changetheme";
      runtimeInputs = [ pkgs.wallust hyprland pkgs.kitty ];
      # Fixed inactive border: wallust's color8 sits too close to color6
      vars = { INACTIVE_BORDER = palette.currentLine; };
    };

    wallpicker = mkScript {
      name = "wallpicker";
      runtimeInputs = with pkgs; [
        findutils coreutils gnused gawk imagemagick rofi awww changetheme
      ];
      vars = {
        WALL_DIR   = "${home}/Pictures/Wallpapers";
        ROFI_THEME = "${config.xdg.configHome}/rofi/vertical_stripes.rasi";
      };
    };

    cheatsheet = mkScript {
      name = "cheatsheet";
      runtimeInputs = with pkgs; [
        hyprland jq rofi procps wl-clipboard libnotify gnome-text-editor
      ];
      vars = cheatsheetColors // {
        DOC_DIR  = "${home}/Documents/Linux";
        FONT     = "${palette.font.mono} 11";
        # Rows per column; 16 fits the laptop panel (eDP-1, 1600x900 logical
        # at scale 1.2). The script grows it only if content would spill.
        MIN_ROWS = "16";
      };
    };

    # Rules come from ./monitors.nix as one-line Lua tables, so the menu
    # re-applies exactly what Hyprland loads at startup
    displaymenu = mkScript {
      name = "displaymenu";
      runtimeInputs = [ hyprland pkgs.jq pkgs.rofi pkgs.libnotify ];
      vars = {
        LAPTOP_OUTPUT = monitors.laptop.output;
        HOME_DESC     = lib.removePrefix "desc:" monitors.home.output;
        LAPTOP_RULE   = toLuaLine monitors.laptop;
        HOME_RULE     = toLuaLine monitors.home;
        FALLBACK_RULE = toLuaLine monitors.fallback;
      };
    };

    # gpu-screen-recorder itself stays on the system PATH (NixOS module
    # wrapper); procps not needed: the script checks /proc directly
    regionrecord = mkScript {
      name = "regionrecord";
      runtimeInputs = [ pkgs.slurp pkgs.libnotify pkgs.coreutils ];
      vars.VIDEO_DIR = "${home}/Videos";
    };

    wallpaperRestore = mkScript {
      name = "wallpaper-restore";
      runtimeInputs = [ pkgs.awww changetheme ];
      vars.DEFAULT_WALLPAPER = "${home}/Pictures/Wallpapers/Dracula Theme/nixos.png";
    };
  };
in
{
  # Expose the packages to the other home modules
  _module.args.scripts = scripts;

  # Put every script on PATH under its new name
  home.packages = lib.attrValues scripts;
}
