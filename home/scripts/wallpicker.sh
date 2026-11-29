# Film-strip wallpaper picker: show cached square thumbnails in rofi, apply
# the chosen wallpaper with awww, then sync the theme.
# Provided by the Nix preamble: WALL_DIR, ROFI_THEME.

CACHE_DIR="$HOME/.cache/wallpicker"

# Create the cache directory if it doesn't exist
mkdir -p "$CACHE_DIR"
cd "$WALL_DIR" || exit 1

# Emit one rofi row per image: real filename + cropped thumbnail as its icon
list_wallpapers() {
  find . -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.gif' \) | sed 's|^\./||' | while read -r file; do
    cache_file="$CACHE_DIR/$(printf '%s' "$file" | md5sum | awk '{print $1}').jpg"

    # Build the thumbnail once; skip images ImageMagick cannot read
    if [ ! -f "$cache_file" ]; then
      magick "$file" -resize "300x300^" -gravity center -extent 300x300 "$cache_file" || continue
    fi

    printf '%s\0icon\x1f%s\n' "$file" "$cache_file"
  done
}

# 1. Let the user pick; Escape (rofi exit 1) means "do nothing".
#    pipefail is off for this one pipeline so only rofi's status counts: a
#    find error (unreadable folder) or the thumbnail loop dying of SIGPIPE
#    (rofi closed before it finished) must not discard a valid pick.
set +o pipefail
CHOICE=$(list_wallpapers | rofi -dmenu -theme "$ROFI_THEME" -p "Select:") || exit 0
set -o pipefail

# 2. Apply the real landscape wallpaper and sync the theme
if [ -n "$CHOICE" ]; then
  TARGET_WALL="$WALL_DIR/$CHOICE"
  awww img "$TARGET_WALL" --transition-type any > /tmp/awww_debug.log 2>&1
  changetheme "$TARGET_WALL"
fi
