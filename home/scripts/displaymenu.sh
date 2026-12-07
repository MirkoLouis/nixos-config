# Win+P-style display menu: Extend / Duplicate / Laptop only / External only
# for whatever external display is plugged in, applied live with
# `hyprctl eval` (no config edit, no reload, so runtime tweaks like the
# wallust border colors and the layout toggle survive).
# Provided by the Nix preamble: LAPTOP_OUTPUT, HOME_DESC, and LAPTOP_RULE /
# HOME_RULE / FALLBACK_RULE (Lua table literals from home/monitors.nix).

# Error handler: show a critical notification and stop
fail() {
  notify-send -u critical "Display Mode" "$1"
  exit 1
}

# Apply one monitor rule: base Lua table, output name, extra Lua statements
# run on the table `r` before it is applied (e.g. 'r.mirror = "eDP-1"')
apply_rule() {
  local base="$1"
  local output="$2"
  local extra="$3"
  local result
  result=$(hyprctl eval "local r = $base; r.output = \"$output\"; r.disabled = false; $extra hl.monitor(r)")
  # hyprctl eval prints "ok" on success, the Lua error otherwise
  if [[ "$result" != "ok" ]]; then
    fail "Could not apply rule to $output: $result"
  fi
}

# ── 1. Find the external display (enabled or disabled) ───────────────────────
MONITORS=$(hyprctl monitors all -j) || fail "Could not read monitors from Hyprland"
EXTERNAL=$(jq -r --arg laptop "$LAPTOP_OUTPUT" \
  '[.[] | select(.name != $laptop)][0] // empty | .name' <<< "$MONITORS")
EXTERNAL_DESC=$(jq -r --arg name "$EXTERNAL" \
  '.[] | select(.name == $name) | .description' <<< "$MONITORS")

# Nothing plugged in: nothing to switch
if [[ -z "$EXTERNAL" ]]; then
  notify-send "Display Mode" "No external display connected"
  exit 0
fi

# The name goes into Lua code, so accept only connector-style names
if [[ ! "$EXTERNAL" =~ ^[A-Za-z0-9-]+$ ]]; then
  fail "Unexpected output name: $EXTERNAL"
fi

# ── 2. Pick the external display's normal rule (home monitor or fallback) ────
EXTERNAL_RULE=$FALLBACK_RULE
if [[ "$EXTERNAL_DESC" == "$HOME_DESC"* ]]; then
  EXTERNAL_RULE=$HOME_RULE
fi

# ── 3. Ask which mode (Escape → rofi exits 1 → do nothing) ───────────────────
CHOICE=$(printf '%s\n' "Extend" "Duplicate" "Laptop only" "External only" \
  | rofi -dmenu -i -p "Display ($EXTERNAL)") || exit 0

# ── 4. Apply it; the screen that stays on is always set up first ────────────
case "$CHOICE" in
  "Extend")
    apply_rule "$LAPTOP_RULE" "$LAPTOP_OUTPUT" ""
    apply_rule "$EXTERNAL_RULE" "$EXTERNAL" ""
    ;;
  "Duplicate")
    apply_rule "$LAPTOP_RULE" "$LAPTOP_OUTPUT" ""
    apply_rule "$EXTERNAL_RULE" "$EXTERNAL" "r.mirror = \"$LAPTOP_OUTPUT\";"
    ;;
  "Laptop only")
    apply_rule "$LAPTOP_RULE" "$LAPTOP_OUTPUT" ""
    apply_rule "$EXTERNAL_RULE" "$EXTERNAL" "r.disabled = true;"
    ;;
  "External only")
    apply_rule "$EXTERNAL_RULE" "$EXTERNAL" ""
    apply_rule "$LAPTOP_RULE" "$LAPTOP_OUTPUT" "r.disabled = true;"
    ;;
  *)
    # Typed text that isn't a menu entry
    fail "Unknown choice: $CHOICE"
    ;;
esac

notify-send "Display Mode" "$CHOICE ($LAPTOP_OUTPUT + $EXTERNAL)"
