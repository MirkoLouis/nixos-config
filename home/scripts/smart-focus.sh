# Layout-aware focus: in the scrolling layout, left/right scroll the tape;
# otherwise move focus in the given direction (l, r, u or d).

DIRECTION="${1:-}"

# Safety check: a direction is required
if [ -z "$DIRECTION" ]; then
  echo "Error: No direction provided. Use l, r, u, or d." >&2
  exit 1
fi

# Fetch current layout
LAYOUT=$(hyprctl -j getoption general:layout | jq -r '.str')

# Scrolling layout: move the viewport; any other layout: directional focus
if [ "$LAYOUT" = "scrolling" ]; then
  if [ "$DIRECTION" = "l" ]; then
    hyprctl dispatch 'hl.dsp.layout("move -col")'
  elif [ "$DIRECTION" = "r" ]; then
    hyprctl dispatch 'hl.dsp.layout("move +col")'
  fi
else
  hyprctl dispatch "hl.dsp.focus({ direction = \"$DIRECTION\" })"
fi
