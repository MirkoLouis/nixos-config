# Toggle Hyprland between the dwindle and scrolling layouts, or (with the
# `getlayout` argument) print the current layout as JSON for ashell.

# Nerd Font Icons
DwindleIcon="󰯌"
ScrollingIcon="󰚉"

# Fetch current layout using jq for safe parsing
CurLayout=$(hyprctl getoption general:layout -j | jq -r .str)

# --- MODE: Get Layout for Ashell ---
if [[ "${1:-}" = "getlayout" ]]; then
  if [[ "$CurLayout" = "scrolling" ]]; then
    LayoutIcon="$ScrollingIcon"
    AltText="scrolling"
  else
    LayoutIcon="$DwindleIcon"
    AltText="dwindle"
  fi

  # Ashell requires both 'text' and 'alt' fields in the JSON
  printf '{"text":"%s [%s]", "alt":"%s"}\n' "$LayoutIcon" "$AltText" "$AltText"
  exit 0
fi

# --- MODE: Toggle Layout (Using Lua Eval) ---
if [[ "$CurLayout" = "scrolling" ]]; then
  hyprctl eval 'hl.config({ general = { layout = "dwindle" } })' > /dev/null
  notify-send -h string:x-dunst-stack-tag:layout "Layout Switched" "$DwindleIcon Dwindle Mode Active"
else
  hyprctl eval 'hl.config({ general = { layout = "scrolling" } })' > /dev/null
  notify-send -h string:x-dunst-stack-tag:layout "Layout Switched" "$ScrollingIcon Scrolling Mode Active"
fi
