# Run once at Hyprland start: wait for the awww daemon, then apply the
# default wallpaper and sync the theme to it.
# Provided by the Nix preamble: DEFAULT_WALLPAPER.

# Wait until the awww daemon answers
until awww query >/dev/null 2>&1; do
  sleep 0.5
done

awww img "$DEFAULT_WALLPAPER"
changetheme "$DEFAULT_WALLPAPER"
