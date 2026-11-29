# Rofi cheatsheet: Hyprland keybinds (read live from `hyprctl binds`) in two
# columns, plus a third column of clickable guides and NixOS commands.
# Provided by the Nix preamble: DOC_DIR, FONT, MIN_ROWS, COLOR_* (hex
# without '#').

# Toggle off if the popup is already open
if pidof rofi > /dev/null; then
  pkill rofi
  exit 0
fi

ROWS=()
ACTIONS=()

# Append one visible row and the shell action run when it is clicked
add_row() {
  ROWS+=("$1")
  ACTIONS+=("$2")
}

# Build an action that copies a command and shows a notification about it
copy_cmd() {
  local cmd="$1"
  local note="$2"
  local newline='\n'
  echo "wl-copy '$cmd' && notify-send 'Copied to Clipboard' '$cmd$newline$newline$note'"
}

# ── 1. Fetch Keybinds from Hyprland ──────────────────────────────────────────
# Render `hyprctl binds -j` as one markup row per bind (fails if hyprctl or
# jq fails, thanks to pipefail)
render_binds() {
  hyprctl binds -j | jq -r \
  --arg purple "#$COLOR_PURPLE" --arg comment "#$COLOR_COMMENT" --arg fg "#$COLOR_FG" '
  map(select(.has_description == true))
  | map(select(
      (.description | test("^(Switch to|Move Window to) Workspace ([2-9]|10)$")) | not
    ))
  | map(
      . as $b
      | (
          [
            (if (($b.modmask / 64 | floor) % 2 == 1) then "SUPER" else empty end),
            (if (($b.modmask / 4  | floor) % 2 == 1) then "CTRL"  else empty end),
            (if (($b.modmask / 8  | floor) % 2 == 1) then "ALT"   else empty end),
            (if (($b.modmask / 1  | floor) % 2 == 1) then "SHIFT" else empty end)
          ] | join(" + ")
        ) as $mods
      | (if $mods != "" then "\($mods) + \($b.key)" else $b.key end) as $combo
      | (
          if $b.description == "Switch to Workspace 1" then
            { combo: "SUPER + 1..0", desc: "Switch to Workspace 1-10" }
          elif $b.description == "Move Window to Workspace 1" then
            { combo: "SUPER + SHIFT + 1..0", desc: "Move Window to Workspace 1-10" }
          else
            { combo: $combo, desc: $b.description }
          end
        )
      | (.combo + "                    ")[0:20] as $padded
      | "<span color=\"\($purple)\" weight=\"bold\">\($padded | @html)</span> <span color=\"\($comment)\">→</span> <span color=\"\($fg)\">\(.desc | @html)</span>"
    )
  | .[]
'
}

# Error handler: if the binds can't be read, say so (notification + a visible
# row) instead of showing silently empty columns; the tips still work
BIND_LINES=()
BIND_ERR=$(mktemp)
trap 'rm -f "$BIND_ERR"' EXIT
if BIND_TEXT=$(render_binds 2> "$BIND_ERR"); then
  if [ -n "$BIND_TEXT" ]; then
    mapfile -t BIND_LINES <<< "$BIND_TEXT"
  fi
else
  notify-send -u critical "Cheatsheet" "Could not read keybinds from Hyprland: $(head -c 200 "$BIND_ERR")"
  BIND_LINES=("<span color='#$COLOR_RED' weight='bold'>⚠  Could not read keybinds (hyprctl/jq failed)</span>")
fi

# ── 2. Define Column 3 Items (Guides, Nix, Aliases) ──────────────────────────
ARROW="<span color='#$COLOR_COMMENT'>→</span>"

# Pairs of (row markup, click action); an empty action makes a plain label
C3_ITEMS=(
  "<span color='#$COLOR_PINK' weight='bold'>󰈙  LINUX GUIDES (CLICK TO OPEN)</span>" ""
  "<span color='#$COLOR_CYAN' underline='single'>🔗 How to format a USB via terminal.txt</span>" "gnome-text-editor '$DOC_DIR/How to format a USB via terminal.txt' &"
  "<span color='#$COLOR_YELLOW' weight='bold'>󱄅  NIX ENVIRONMENTS (CLICK TO COPY)</span>" ""
  "<span color='#$COLOR_PURPLE'>nix-shell -p &lt;pkg&gt;</span> $ARROW Temp shell" "$(copy_cmd 'nix-shell -p ' 'Enter a temporary shell with a package installed')"
  "<span color='#$COLOR_PURPLE'>nix develop</span> $ARROW Dev environment" "$(copy_cmd 'nix develop' 'Enter a development environment defined in a flake.nix')"
  "<span color='#$COLOR_GREEN' weight='bold'>󰒃  NIXOS COMMANDS (CLICK TO COPY)</span>" ""
  "<span color='#$COLOR_YELLOW'>sudo nixos-firewall-tool open tcp</span> $ARROW Open FW" "$(copy_cmd 'sudo nixos-firewall-tool open tcp ' 'Opens a TCP port immediately without rebuilding')"
  "<span color='#$COLOR_YELLOW'>sudo nixos-rebuild test --flake</span> $ARROW Test RAM" "$(copy_cmd 'sudo nixos-rebuild test --flake /etc/nixos/#MirkoInNIXOS' 'Applies config live in RAM without adding a boot entry')"
  "<span color='#$COLOR_ORANGE' weight='bold'>󰒓  CUSTOM FISH ALIASES (CLICK TO COPY)</span>" ""
  "<span color='#$COLOR_PURPLE'>nixos-update</span> $ARROW Commit, rebuild &amp; push" "$(copy_cmd 'nixos-update' 'git add + commit, then nixos-rebuild switch, then git push. A failed build undoes the commit and keeps the changes staged.')"
  "<span color='#$COLOR_PURPLE'>nixos-upgrade</span> $ARROW Update all inputs, then update" "$(copy_cmd 'nixos-upgrade' 'nix flake update (all inputs), then the nixos-update steps.')"
  "<span color='#$COLOR_PURPLE'>nixos-upgrade-safe</span> $ARROW Skip kernel update" "$(copy_cmd 'nixos-upgrade-safe' 'nix flake update nixpkgs home-manager only (CachyOS kernel stays pinned), then the nixos-update steps.')"
  "<span color='#$COLOR_PURPLE'>nixos-bios</span> $ARROW Reboot to UEFI/BIOS" "$(copy_cmd 'nixos-bios' 'systemctl reboot --firmware-setup')"
  "<span color='#$COLOR_PURPLE'>nixos-cleanup</span> $ARROW Garbage collect 7d" "$(copy_cmd 'nixos-cleanup' 'sudo nix-collect-garbage --delete-older-than 7d')"
  "<span color='#$COLOR_PURPLE'>nixos-optimize</span> $ARROW Optimize Nix store" "$(copy_cmd 'nixos-optimize' 'sudo nix store optimise')"
)

# ── 3. Dynamically Calculate Rows ────────────────────────────────────────────
TOTAL_BINDS=${#BIND_LINES[@]}
C3_COUNT=$((${#C3_ITEMS[@]} / 2))

# Start from MIN_ROWS (sized for the laptop panel); grow only if the
# keybinds (2 columns, 1 header row each) or column 3 would spill over
LINES=$MIN_ROWS
BIND_ROWS=$(( (TOTAL_BINDS + 1) / 2 + 1 ))
if (( LINES < BIND_ROWS )); then
  LINES=$BIND_ROWS
fi
if (( LINES < C3_COUNT )); then
  LINES=$C3_COUNT
fi

# Fill one keybind column with exactly LINES - 1 rows (padding when out of binds)
B_IDX=0
fill_bind_column() {
  local i
  for (( i = 1; i < LINES; i++ )); do
    if (( B_IDX < TOTAL_BINDS )); then
      add_row "${BIND_LINES[$B_IDX]}" ""
      B_IDX=$((B_IDX + 1))
    else
      add_row " " ""
    fi
  done
}

# ── 4. Populate Column 1 & Column 2 (Keybinds) ───────────────────────────────
add_row "<span color='#$COLOR_GREEN' weight='bold'>󰌌  KEYBINDS (PART 1)</span>" ""
fill_bind_column
add_row "<span color='#$COLOR_GREEN' weight='bold'>󰌌  KEYBINDS (PART 2)</span>" ""
fill_bind_column

# ── 5. Populate Column 3 (Guides & Tips) ─────────────────────────────────────
for (( i = 0; i < ${#C3_ITEMS[@]}; i += 2 )); do
  add_row "${C3_ITEMS[$i]}" "${C3_ITEMS[$i+1]}"
done

# Pad the bottom of Column 3 with empty space so the layout stays locked
for (( i = C3_COUNT; i < LINES; i++ )); do
  add_row " " ""
done

# ── 6. Render Rofi Popup (Escape → rofi exits 1 → nothing to do) ─────────────
SELECTED_IDX=$(printf "%s\n" "${ROWS[@]}" | rofi -dmenu -i -markup-rows \
  -format 'i' \
  -hover-select \
  -me-select-entry '' \
  -me-accept-entry MousePrimary \
  -p "󰘳  Cheatsheet & NixOS Tips" \
  -theme-str "
    window {
      width: 90%;
      background-color: #$COLOR_BG;
      border: 2px;
      border-color: #$COLOR_PURPLE;
      border-radius: 10px;
      padding: 24px;
    }
    mainbox {
      background-color: transparent;
      spacing: 16px;
      children: [ inputbar, listview ];
    }
    inputbar {
      background-color: #$COLOR_CURRENT_LINE;
      text-color: #$COLOR_FG;
      border-radius: 6px;
      padding: 10px 14px;
      children: [ prompt, entry ];
    }
    prompt {
      background-color: transparent;
      text-color: #$COLOR_PURPLE;
      margin: 0px 10px 0px 0px;
    }
    entry {
      background-color: transparent;
      text-color: #$COLOR_FG;
      placeholder: 'Search...';
      placeholder-color: #$COLOR_COMMENT;
    }
    listview {
      background-color: transparent;
      columns: 3;
      lines: $LINES;
      dynamic: false;
      fixed-height: true;
      fixed-columns: true;
      flow: vertical;
      spacing: 12px;
      scrollbar: false;
    }
    element {
      background-color: transparent;
      text-color: #$COLOR_FG;
      border-radius: 5px;
      padding: 6px 10px;
    }
    element selected.normal {
      background-color: #$COLOR_CURRENT_LINE;
      text-color: #$COLOR_GREEN;
    }
    element-text {
      background-color: transparent;
      text-color: inherit;
      font: \"$FONT\";
    }
  ") || exit 0

# ── 7. Execute Action if a Guide or Tip Was Clicked ──────────────────────────
# Actions come only from this script's own constant table above.
if [[ "$SELECTED_IDX" =~ ^[0-9]+$ ]]; then
  ACTION="${ACTIONS[$SELECTED_IDX]:-}"
  if [[ -n "$ACTION" ]]; then
    eval "$ACTION"
  fi
fi
