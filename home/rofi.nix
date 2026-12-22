{ config, pkgs, palette, ... }:

# ══ Rofi launcher ════════════════════════════════════════════════════════════
# Main config + Dracula theme through programs.rofi; the wallpaper-picker
# themes as plain .rasi files next to it (wallpicker reads vertical_stripes).

let
  inherit (config.lib.formats.rasi) mkLiteral;

  # Shorthand: a palette color as a rasi literal ("#rrggbb" or "#rrggbbaa")
  color = hex: mkLiteral "#${hex}";
in
{
  programs.rofi = {
    enable = true;
    # rofi only loads plugins from its own lib/rofi, so a plugin in
    # systemPackages is invisible to it; this builds rofi with them wrapped in
    plugins = [ pkgs.rofi-calc ];  # `calc` mode (SUPER + equal)

    # ── configuration { … } (only the keys set in the old config.rasi) ─────
    settings = {
      font                = "${palette.font.mono} 12";
      modes               = "window,drun,run,combi";
      combi-modes         = "window,drun,run";
      show-icons          = true;
      drun-display-format = "{name}";
      disable-history     = true;
      display-window      = "Windows";
      display-run         = "Run";
      display-drun        = "Apps";
      timeout = {
        action = "kb-cancel";
        delay  = 0;
      };
      filebrowser = {
        directories-first = true;
        sorting-method    = "name";
      };
    };

    # ── Dracula theme (was draculatheme.rasi) ──────────────────────────────
    theme = {
      "*" = {
        # Dracula base palette
        drac-bg        = color palette.bg;
        drac-window-bg = color "${palette.bg}4d";  # 30% opaque window
        drac-curline   = color palette.currentLine;
        drac-fg        = color palette.fg;
        drac-comment   = color palette.comment;
        drac-cyan      = color palette.cyan;
        drac-green     = color palette.green;
        drac-orange    = color palette.orange;
        drac-pink      = color palette.pink;
        drac-purple    = color palette.purple;
        drac-red       = color palette.red;
        drac-yellow    = color palette.yellow;

        # Rofi variable mapping
        background     = mkLiteral "var(drac-window-bg)";
        foreground     = mkLiteral "var(drac-fg)";
        border-color   = mkLiteral "var(drac-purple)";
        separatorcolor = mkLiteral "var(drac-comment)";

        # Normal entries (transparent so boxes don't stack)
        normal-background           = mkLiteral "transparent";
        normal-foreground           = mkLiteral "var(drac-fg)";
        alternate-normal-background = mkLiteral "transparent";
        alternate-normal-foreground = mkLiteral "var(drac-fg)";

        # Selected entries (solid purple highlight, dark text)
        selected-normal-background = mkLiteral "var(drac-purple)";
        selected-normal-foreground = mkLiteral "var(drac-bg)";

        # Urgent entries (errors / alerts)
        urgent-background           = mkLiteral "transparent";
        urgent-foreground           = mkLiteral "var(drac-red)";
        alternate-urgent-background = mkLiteral "transparent";
        alternate-urgent-foreground = mkLiteral "var(drac-red)";
        selected-urgent-background  = mkLiteral "var(drac-red)";
        selected-urgent-foreground  = mkLiteral "var(drac-bg)";

        # Active entries (running / toggled)
        active-background           = mkLiteral "transparent";
        active-foreground           = mkLiteral "var(drac-green)";
        alternate-active-background = mkLiteral "transparent";
        alternate-active-foreground = mkLiteral "var(drac-green)";
        selected-active-background  = mkLiteral "var(drac-purple)";
        selected-active-foreground  = mkLiteral "var(drac-bg)";

        background-color = mkLiteral "transparent";
        spacing          = 2;
      };

      window = {
        padding          = mkLiteral "8px";
        background-color = mkLiteral "var(background)";
        border           = 0;
        border-radius    = mkLiteral "6px";
      };

      mainbox = {
        padding = mkLiteral "4px";
        border  = 0;
      };

      element = {
        padding       = mkLiteral "4px 8px";
        cursor        = mkLiteral "pointer";
        spacing       = mkLiteral "8px";
        border        = 0;
        border-radius = mkLiteral "4px";
      };

      # ── Element states: background/text per normal/urgent/active ─────────
      "element normal.normal"      = { background-color = mkLiteral "var(normal-background)";           text-color = mkLiteral "var(normal-foreground)"; };
      "element normal.urgent"      = { background-color = mkLiteral "var(urgent-background)";           text-color = mkLiteral "var(urgent-foreground)"; };
      "element normal.active"      = { background-color = mkLiteral "var(active-background)";           text-color = mkLiteral "var(active-foreground)"; };
      "element selected.normal"    = { background-color = mkLiteral "var(selected-normal-background)";  text-color = mkLiteral "var(selected-normal-foreground)"; };
      "element selected.urgent"    = { background-color = mkLiteral "var(selected-urgent-background)";  text-color = mkLiteral "var(selected-urgent-foreground)"; };
      "element selected.active"    = { background-color = mkLiteral "var(selected-active-background)";  text-color = mkLiteral "var(selected-active-foreground)"; };
      "element alternate.normal"   = { background-color = mkLiteral "var(alternate-normal-background)"; text-color = mkLiteral "var(alternate-normal-foreground)"; };
      "element alternate.urgent"   = { background-color = mkLiteral "var(alternate-urgent-background)"; text-color = mkLiteral "var(alternate-urgent-foreground)"; };
      "element alternate.active"   = { background-color = mkLiteral "var(alternate-active-background)"; text-color = mkLiteral "var(alternate-active-foreground)"; };

      element-text = {
        background-color = mkLiteral "transparent";
        cursor           = mkLiteral "inherit";
        highlight        = mkLiteral "inherit";
        text-color       = mkLiteral "inherit";
      };

      element-icon = {
        background-color = mkLiteral "transparent";
        size             = mkLiteral "1.2000em";
        cursor           = mkLiteral "inherit";
        text-color       = mkLiteral "inherit";
      };

      message = {
        padding      = mkLiteral "4px";
        border-color = mkLiteral "var(separatorcolor)";
        border       = mkLiteral "1px solid 0px 0px";
      };

      textbox.text-color = mkLiteral "var(foreground)";

      listview = {
        padding      = mkLiteral "6px 0px 0px";
        scrollbar    = false;
        border-color = mkLiteral "var(separatorcolor)";
        spacing      = mkLiteral "4px";
        fixed-height = 0;
        border       = mkLiteral "1px solid 0px 0px";
      };

      scrollbar = {
        width        = mkLiteral "4px";
        padding      = 0;
        handle-width = mkLiteral "6px";
        border       = 0;
        handle-color = mkLiteral "var(drac-comment)";
      };

      sidebar = {
        border-color = mkLiteral "var(separatorcolor)";
        border       = mkLiteral "1px solid 0px 0px";
      };

      button = {
        cursor     = mkLiteral "pointer";
        spacing    = 0;
        text-color = mkLiteral "var(normal-foreground)";
      };

      "button selected" = {
        background-color = mkLiteral "var(selected-normal-background)";
        text-color       = mkLiteral "var(selected-normal-foreground)";
      };

      "num-filtered-rows, num-rows, textbox-num-sep" = {
        expand     = false;
        text-color = mkLiteral "var(drac-comment)";
      };

      textbox-num-sep.str = "/";

      inputbar = {
        padding    = mkLiteral "4px";
        spacing    = mkLiteral "4px";
        text-color = mkLiteral "var(normal-foreground)";
        children   = [ "prompt" "textbox-prompt-colon" "entry" "num-filtered-rows" "textbox-num-sep" "num-rows" ];
      };

      entry = {
        text-color        = mkLiteral "var(normal-foreground)";
        cursor            = mkLiteral "text";
        spacing           = 0;
        placeholder-color = mkLiteral "var(drac-comment)";
        placeholder       = "Type to filter";
      };

      prompt = {
        spacing    = 0;
        text-color = mkLiteral "var(drac-pink)";
      };

      textbox-prompt-colon = {
        margin     = mkLiteral "0px 4px 0px 0px";
        expand     = false;
        str        = ":";
        text-color = mkLiteral "var(drac-pink)";
      };
    };
  };

  # ── Wallpaper-picker themes (standalone .rasi, loaded with -theme) ───────
  # Used by the `wallpicker` script (ROFI_THEME)
  xdg.configFile."rofi/vertical_stripes.rasi".text = ''
    configuration {
        show-icons: true;
    }

    window {
        width: 1860px;
        anchor: center;
        location: center;
        background-color: transparent;
        border: 0px;
    }

    mainbox {
        background-color: transparent;
        children: [ listview ];
    }

    listview {
        background-color: transparent;
        layout: horizontal;
        spacing: 5px;
        scrollbar: false;
        /* Dropped to exactly 6 images */
        lines: 6;
    }

    element {
        background-color: transparent;
        border-radius: 12px;
        padding: 0px;
    }

    element selected.normal {
        background-color: #${palette.comment}66;
        border: 3px;
        border-color: #${palette.purple};
    }

    element-icon {
        size: 300px;
        horizontal-align: 0.5;
        background-color: transparent;
    }

    element-text {
        enabled: false;
    }
  '';

  # Alternative picker theme (not used by any script today)
  xdg.configFile."rofi/filmtape.rasi".text = ''
    configuration {
        show-icons: true;
    }

    window {
        width: 100%;
        height: 250px;
        anchor: center;
        location: center;
        x-offset: 0;
        y-offset: 0;
        background-color: #${palette.bg}cc;
        children: [ listview ];
    }

    listview {
        layout: horizontal;
        spacing: 15px;
        padding: 15px;
        background-color: transparent;
        border: 0px;
        /* Optional: uncomment the lines below to create physical "film tape" borders */
        /* border-top: 10px dashed #000000; */
        /* border-bottom: 10px dashed #000000; */
    }

    element {
        orientation: vertical;
        padding: 5px;
        background-color: transparent;
        border-radius: 8px;
    }

    element selected.normal {
        background-color: #${palette.comment};
        border: 2px;
        border-color: #${palette.purple};
    }

    element-icon {
        size: 200px; /* Forces giant thumbnails */
        horizontal-align: 0.5;
        background-color: transparent;
    }

    element-text {
        /* Hide the text so it's just a pure image strip */
        enabled: false;
    }
  '';
}
