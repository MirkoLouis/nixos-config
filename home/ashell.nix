{ lib, pkgs, palette, scripts, ... }:

# ══ ashell status bar config ═════════════════════════════════════════════════
# Generated with pkgs.formats.toml rather than programs.ashell: that module
# rewrites camelCase keys to snake_case with no way to opt out, and ashell
# expects `CustomModule` as written. The unit lives in home/hyprland.nix.
# Keys follow the ashell 0.10.0 docs (the version in the pinned nixpkgs):
# https://malpenzibo.github.io/ashell/docs/0.10.0/configuration

let
  hex = name: "#${palette.${name}}";
in
{
  xdg.configFile."ashell/config.toml".source = (pkgs.formats.toml { }).generate "ashell-config.toml" {
    language = "en-US";
    region   = "en-US";
    outputs  = "All";
    position = "Top";
    layer    = "Top";

    animations.enabled = true;

    # ── Module placement (layout icon + window title on the left) ──────────
    modules = {
      left   = [ "HyprlandLayout" "WindowTitle" ];
      center = [ "Workspaces" ];
      right  = [ "Tray" "Notifications" "MediaPlayer" "Privacy" "Settings" "Tempo" ];
    };

    # Built-in active-window title (replaces the old hyprctl/jq custom module)
    window_title = {
      mode                        = "Title";
      truncate_title_after_length = 30;
    };

    media_player = {
      max_text_length  = 50;  # was max_title_length, not a 0.10.0 key
      indicator_format = "Icon";
    };

    tempo.clock_format = "%m/%d/%Y %I:%M %p";

    notifications = {
      format          = "%H:%M";
      show_timestamps = true;
      show_bodies     = true;
    };

    # ── Custom modules ─────────────────────────────────────────────────────
    CustomModule = [
      # Current layout icon (dwindle / scrolling); listen_cmd is long-lived
      {
        name       = "HyprlandLayout";
        type       = "Text";
        listen_cmd = "sh -c 'while true; do ${lib.getExe scripts.layoutswitch} getlayout; sleep 0.5; done'";
      }
    ];

    # ── Settings panel ─────────────────────────────────────────────────────
    settings = {
      # Audio mapping
      audio_sinks_more_cmd   = "pavucontrol -t 3";
      audio_sources_more_cmd = "pavucontrol -t 4";

      # Network & Bluetooth mapping
      wifi_more_cmd      = "nm-connection-editor";
      vpn_more_cmd       = "nm-connection-editor";
      bluetooth_more_cmd = "overskride";

      # Hide the airplane mode and idle inhibitor buttons
      remove_airplane_btn = true;
      remove_idle_btn     = true;

      # Which indicators appear, in order
      indicators = [ "Bluetooth" "Network" "Audio" "Microphone" "Brightness" ];
    };

    # ── Appearance (colors from home/theme.nix) ────────────────────────────
    # `style = "Islands"` is gone: not a 0.10.0 key; islands
    # ([appearance.bar] surface = "transparent") is the default look
    appearance = {
      font_name     = palette.font.ui;
      success_color = hex "green";
      warning_color = hex "yellow";
      danger_color  = hex "red";
      text_color    = hex "fg";

      # Iterates through Purple, Pink, and Cyan for different monitors
      workspace_colors = [ (hex "purple") (hex "pink") (hex "cyan") ];

      primary_color = {
        base = hex "ashellPrimary";
        text = hex "bg";
      };

      background_color = {
        base   = hex "bg";
        weak   = hex "currentLine";
        strong = hex "comment";
      };
    };
  };
}
