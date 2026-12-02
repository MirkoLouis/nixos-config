# Generate a palette from a wallpaper with wallust, then recolor Hyprland
# borders and every running kitty window.

TARGET_WALL="${1:-}"

# A wallpaper path is required
if [ -z "$TARGET_WALL" ]; then
  echo "usage: changetheme <wallpaper>" >&2
  exit 1
fi

# Generate the palette silently
wallust run -q "$TARGET_WALL"

# Load the generated colors (written by the wallust `bash` template)
COLORS_FILE="$HOME/.cache/wallust/colors.sh"
if [ ! -f "$COLORS_FILE" ]; then
  echo "changetheme: wallust produced no colors.sh" >&2
  exit 1
fi
color6=""
# shellcheck source=/dev/null
source "$COLORS_FILE"

# The active border color must be present before touching Hyprland
if [ -z "$color6" ]; then
  echo "changetheme: colors.sh is missing color6" >&2
  exit 1
fi

# Active follows the wallpaper; inactive is the fixed palette color from the
# Nix preamble (INACTIVE_BORDER) so focus stays distinguishable
ACTIVE="${color6//#/}"
INACTIVE="$INACTIVE_BORDER"

# --- HYPRLAND ---
hyprctl eval "hl.config({ general = { [\"col.active_border\"] = \"rgb($ACTIVE)\", [\"col.inactive_border\"] = \"rgb($INACTIVE)\" } })" > /dev/null

# --- KITTY --- recolor each kitty that exposes a remote-control socket
for socket in /tmp/kitty-*.sock; do
  if [ -S "$socket" ]; then
    kitty @ --to "unix:$socket" set-colors -a "$HOME/.cache/wallust/colors-kitty.conf" \
      || echo "changetheme: kitty at $socket did not respond" >&2
  fi
done
