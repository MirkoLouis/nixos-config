# Hyprland session config → home-manager Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Generate the whole Hyprland session (compositor Lua config, hypridle, ashell, rofi, wallust, helper scripts) from this flake via home-manager, with one shared palette.

**Architecture:** New home-manager files under `home/`, imported from `home.nix`. A palette attrset and a scripts attrset are passed to all of them through `_module.args`. Hyprland uses HM's `wayland.windowManager.hyprland` with `configType = "lua"`, Nix-data settings and a `bind` helper. Services stay bound to UWSM's `wayland-session@hyprland.desktop.target`.

**Tech Stack:** NixOS unstable (nixpkgs `d6524aa`), home-manager `448c15a`, Hyprland Lua config, UWSM, `writeShellApplication`.

**Spec:** `docs/superpowers/specs/2026-11-29-hyprland-to-nix-design.md`

## Global Constraints

- 2-space indent in Nix. Section banners `# ══ … ══` / `# ── … ──`. A short comment on each logical block.
- Claude edits files only. The user activates with `nixos-update` (which runs `git add .`, then rebuild, commit, push). Claude never runs `nixos-rebuild switch`, `git commit` or `git push`.
- Every task leaves the config buildable and safe to activate on its own.
- `wayland.windowManager.hyprland`: `configType = "lua"`, `package = null`, `portalPackage = null`, `systemd.enable = false`.
- Hyprland-only units: target `wayland-session@hyprland.desktop.target`.
- Scripts: `writeShellApplication` with default strict mode. No `bashOptions = [ ]` and no `excludeShellChecks`. `hyprctl` comes from `osConfig.programs.hyprland.package`.
- Bind order and descriptions are identical to today's `~/.config/hypr/hyprland.lua` (49 `hl.bind` calls). The only intended visible change: ashell `modules.left = [ "HyprlandLayout" "HyprlandTitle" ]`.
- Palette hex values are stored without `#`.

### Verification harness (used by every task)

Eval runs from the container with a `path:` flake ref, so new files don't need to be git-added:

```bash
F='path:/run/host/etc/nixos'
HM="$F#nixosConfigurations.MirkoInNIXOS.config.home-manager.users.mirkolouis"
```

- `nix eval --raw "$HM.<attr>"` checks generated text. `nix build --no-link --print-out-paths "$HM.<attr>"` builds generated files that are derivations.
- If the guardrail hook blocks these commands, give the user the exact command to run with `! <command>`. Paste nothing as passed until its output has been seen.
- **Script text:** `nix eval --raw "$HM.home.packages" --apply 'ps: (builtins.head (builtins.filter (p: (p.pname or p.name or "") == "NAME") ps)).text'`. If `.text` is missing from the derivation, fall back to building that package (this runs shellcheck in its `checkPhase`).
- **Lua syntax:** `| nix shell nixpkgs#lua5_4 -c luac -p -`

## Review Focus

1. **`systemd.enable = false` with UWSM.** Nothing may start Hyprland-only units under Plasma. Task 5 asserts that no generated unit references `graphical-session.target` or `hyprland-session.target`.
2. **Lua string escaping in binds.** Commands contain `'`, `"`, `$(…)` and `~`. The `exec` helper must use `builtins.toJSON` rather than hand escaping. Task 5 runs `luac -p` and greps the CTRL+Print grim command.
3. **Strict mode in `cheatsheet`.** `((B_IDX++))` at 0, unset `$1`, and `pidof` returning 1 must not abort the script. Task 2 runs shellcheck and a dry run with `bash -n`; Task 6 runs the cheatsheet for real.
4. **`changetheme` sourcing a missing `~/.cache/wallust/colors.sh`** (first run, before wallust has ever run). It must exit non-zero with a message, not hit an unbound variable. Task 2 checks the guard.
5. **Existing unmanaged files** (`~/.config/hypr/hyprland.lua` and the rest) must be moved to `*.bak`, not cause an activation failure. Task 6 checks the `.bak` files.

---

### Task 1: Shared palette; kitty and dunst read it

**Files:**
- Create: `home/theme.nix`
- Modify: `home.nix` (imports, `_module.args.palette`, `programs.kitty.settings` colors, `services.dunst.settings` colors and font)

**Interfaces:**
- Produces: the module arg `palette`, an attrset of hex strings without `#`:
  - Dracula base colors: `bg = "282a36"`, `currentLine = "44475a"`, `fg = "f8f8f2"`, `comment = "6272a4"`, `cyan = "8be9fd"`, `green = "50fa7b"`, `orange = "ffb86c"`, `pink = "ff79c6"`, `purple = "bd93f9"`, `red = "ff5555"`, `yellow = "f1fa8c"`, `white = "ffffff"`, `cccccc = "cccccc"`, `ashellPrimary = "353847"`
  - kitty's extra shades: `black = "21222c"`, `brightRed = "ff6e6e"`, `brightGreen = "69ff94"`, `brightYellow = "ffffa5"`, `brightPurple = "d6acff"`, `brightPink = "ff92df"`, `brightCyan = "a4ffff"`
  - Fonts: `font.mono = "Inconsolata Nerd Font Mono"`, `font.ui = "Inconsolata Nerd Font"`
  - Hyprland-only consumers also use `palette.purple` / `palette.comment` for borders.

- [ ] **Step 1: Record today's values (baseline)**
  Run: `nix eval --json "$HM.programs.kitty.settings" > $SCRATCH/kitty-before.json` and the same for `"$HM.services.dunst.settings"` → `dunst-before.json`.
  Expected: both files are written and non-empty.
- [ ] **Step 2: Create `home/theme.nix`**, a plain attrset with the values above. Set `_module.args.palette = import ./home/theme.nix;` in `home.nix`.
- [ ] **Step 3: Replace the literal hex values** in kitty and dunst with `"#${palette.x}"`, and the font names with `palette.font.*`.
- [ ] **Step 4: Verify nothing changed**
  Run: `diff <(jq -S . $SCRATCH/kitty-before.json) <(nix eval --json "$HM.programs.kitty.settings" | jq -S .)`, then the same for dunst.
  Expected: empty diff for both.
- [ ] **Step 5: Hand-off.** Tell the user Task 1 is safe to activate with `nixos-update "use shared palette for kitty and dunst"`. Activating is optional now; it's required before Task 6.

### Task 2: Package the helper scripts

**Files:**
- Create: `home/scripts.nix`
- Create: `home/scripts/{layoutswitch,smart-focus,changetheme,wallpicker,cheatsheet,wallpaper-restore}.sh`, copied from `~/.local/bin/*.sh`. `wallpaper-restore.sh` is new and replaces the inline `bash -c "until awww query …"` in today's start hook.
- Modify: `home.nix` (import `./home/scripts.nix`)

**Interfaces:**
- Consumes: `palette` (Task 1), `osConfig`, `config.home.homeDirectory`, `config.xdg.configHome`
- Produces: the module arg `scripts` with attrs `layoutswitch`, `smartFocus`, `changetheme`, `wallpicker`, `cheatsheet`, `wallpaperRestore`. Each is a derivation; its binary is `lib.getExe scripts.<attr>`. All six are added to `home.packages`.
- `mkScript = { name, runtimeInputs, vars ? { } }: pkgs.writeShellApplication { … text = preamble vars + builtins.readFile ./scripts/${name}.sh; }`
  - `preamble` emits one `readonly KEY=${lib.escapeShellArg value}` line per attribute, in `vars` attribute order.
  - Script bodies use these variables and contain no hard-coded `/home/mirkolouis` or `~/.local/bin` paths.

| name | runtimeInputs | vars |
|---|---|---|
| layoutswitch | hyprland, jq, libnotify | none |
| smart-focus | hyprland, jq | none |
| changetheme | wallust, hyprland, kitty | none |
| wallpicker | findutils, coreutils, gnused, gawk, imagemagick, rofi, awww, scripts.changetheme | `WALL_DIR = "${home}/Pictures/Wallpapers"`, `ROFI_THEME = "${configHome}/rofi/vertical_stripes.rasi"` |
| cheatsheet | hyprland, jq, rofi, procps, wl-clipboard, libnotify, gnome-text-editor | `DOC_DIR = "${home}/Documents/Linux"`, `COLOR_<NAME>` for every palette color used (purple, comment, fg, pink, cyan, yellow, green, orange, bg, currentLine), `FONT = "${palette.font.mono} 11"` |
| wallpaper-restore | awww, scripts.changetheme | `DEFAULT_WALLPAPER = "${home}/Pictures/Wallpapers/Dracula Theme/nixos.png"` |

("hyprland" in the table means `osConfig.programs.hyprland.package`.)

Strict-mode fixes for the script bodies (behavior stays the same):
- `cheatsheet`: change `((B_IDX++))` to `B_IDX=$((B_IDX + 1))`. `eval "$ACTION"` stays.
- `layoutswitch` / `smart-focus`: read optional arguments as `${1:-}`.
- `changetheme`: if `~/.cache/wallust/colors.sh` is missing after `wallust run`, print `changetheme: wallust produced no colors.sh` to stderr and `exit 1`. Mark the `source` line with `# shellcheck source=/dev/null`, because its path is genuinely dynamic.
- `wallpicker` calls `changetheme` by name (it's on PATH through runtimeInputs).
- `wallpaper-restore`: `until awww query >/dev/null 2>&1; do sleep 0.5; done`, then `awww img "$DEFAULT_WALLPAPER"`, then `changetheme "$DEFAULT_WALLPAPER"`.

- [ ] **Step 1: Write the scripts and `home/scripts.nix`** as specified above.
- [ ] **Step 2: Shellcheck each generated script.** Run the "Script text" command from the harness for each of the 6 names, piped to `shellcheck -s bash -`.
  Expected: no output, exit 0, for all six.
- [ ] **Step 3: Syntax-check each script.** Pipe the same text to `bash -n`.
  Expected: exit 0.
- [ ] **Step 4: Check the generated text.** It must contain no `/home/mirkolouis` literal outside the `readonly` preamble, and the cheatsheet preamble must contain `readonly COLOR_PURPLE='bd93f9'`.
  Run: `grep -n` on the output.
  Expected: the cheatsheet match is found; the home-path grep outside the preamble finds nothing.
- [ ] **Step 5: Hand-off.** Safe to activate: the scripts land on PATH under new names, and nothing references them yet.

### Task 3: rofi and wallust

**Files:**
- Create: `home/rofi.nix`, `home/wallust.nix`
- Modify: `home.nix` (imports)

**Interfaces:**
- Consumes: `palette`
- Produces: `${config.xdg.configHome}/rofi/vertical_stripes.rasi`, the path that `scripts.wallpicker`'s `ROFI_THEME` expects. Also `filmtape.rasi` next to it.

rofi settings:
- `programs.rofi.enable = true`, `font = "${palette.font.mono} 12"`.
- `extraConfig` holds today's uncommented keys:
  - `modes = "window,drun,run,combi"`, `combi-modes = "window,drun,run"`
  - `show-icons = true`, `drun-display-format = "{name}"`, `disable-history = true`
  - `display-window = "Windows"`, `display-run = "Run"`, `display-drun = "Apps"`
  - sections `timeout = { action = "kb-cancel"; delay = 0; }` and `filebrowser = { directories-first = true; sorting-method = "name"; }`
- `theme` is an attrset that transcribes `draculatheme.rasi` section by section, with `mkLiteral` throughout:
  - The `*` section defines `drac-*` from the palette (`drac-window-bg = mkLiteral "#${palette.bg}4d"`), and the mappings stay `mkLiteral "var(drac-…)"`.
  - The commented-out `window` block is dropped.
- Side themes are `xdg.configFile."rofi/<name>.rasi".text` with palette interpolation. The `rgba(98, 114, 164, 0.4)` in vertical_stripes becomes `#${palette.comment}66`.

wallust settings:
- `programs.wallust.enable = true`.
- `settings = { backend = "fastresize"; color_space = "lab"; palette = "dark16"; check_contrast = true; templates = { bash = { template = "colors.sh"; target = "~/.cache/wallust/colors.sh"; }; kitty = { template = "colors-kitty.conf"; target = "~/.cache/wallust/colors-kitty.conf"; }; }; }`
- Templates go in `xdg.configFile."wallust/templates/colors.sh"` and `."colors-kitty.conf"`, with text identical to today's.

- [ ] **Step 1: Write both files and their imports.**
- [ ] **Step 2: Check the rofi config.** Eval `"$HM.home.file"` with `--apply builtins.attrNames` to find the `config.rasi` key and the theme's `xdg.dataFile` key. Then eval `.text`, or build `.source`.
  Expected:
  - contains `modes: "window,drun,run,combi";`
  - contains a `timeout {` block with `action: "kb-cancel";`
  - contains an `@theme` line pointing at the installed theme
  - the theme file contains `drac-purple: #bd93f9;` and `background: var(drac-window-bg);`
- [ ] **Step 3: Check the wallust files.** Eval `"$HM.xdg.configFile.\"wallust/wallust.toml\""`, building `.source` if it's a derivation, and the two templates.
  Expected: the TOML has `backend = "fastresize"` and both `[templates.*]` targets. `diff` of each template against `~/.config/wallust/templates/*` is empty.
- [ ] **Step 4: Check the side themes.** `diff` the generated `vertical_stripes.rasi` against today's file.
  Expected: the only difference is the `rgba(…)` → `#6272a466` line.
- [ ] **Step 5: Hand-off.** Safe to activate. The old rofi and wallust files become `*.bak`.

### Task 4: ashell config

**Files:**
- Create: `home/ashell.nix`
- Modify: `home.nix` (imports)

**Interfaces:**
- Consumes: `palette`, `scripts.layoutswitch`
- Produces: `xdg.configFile."ashell/config.toml".source = (pkgs.formats.toml { }).generate "ashell-config.toml" { … }`

The settings are today's `config.toml`, key for key, with these changes:
- `modules.left = [ "HyprlandLayout" "HyprlandTitle" ]`
- The `CustomModule` list keeps PascalCase keys and its two entries. `HyprlandLayout.listen_cmd` becomes `"sh -c 'while true; do ${lib.getExe scripts.layoutswitch} getlayout; sleep 0.5; done'"`. `HyprlandTitle.listen_cmd` is a Nix `''` string with the same shell/jq text as today.
- All colors become `"#${palette.x}"` (`primary_color.base` uses `palette.ashellPrimary`, defined in Task 1). `font_name = palette.font.ui`.

- [ ] **Step 1: Write `home/ashell.nix` and its import.**
- [ ] **Step 2: Compare against today's file.** Build `"$HM.xdg.configFile.\"ashell/config.toml\".source"`, then compare it to `~/.config/ashell/config.toml` after normalizing both with `nix shell nixpkgs#remarshal -c toml2json` and `jq -S`.
  Expected: the diff shows only `modules.left` and the layoutswitch path in `CustomModule[1].listen_cmd`.
- [ ] **Step 3: Hand-off.** Safe to activate. The existing `ashell` unit (still in `home.nix`) picks up the new config on restart.

### Task 5: Hyprland and hypridle modules; move the units

**Files:**
- Create: `home/hyprland.nix`
- Modify: `home.nix`: remove the `hyprlandService` let-binding and the `systemd.user.services` block (they move into `home/hyprland.nix`). Import `./home/hyprland.nix`.

**Interfaces:**
- Consumes: `palette`, `scripts.layoutswitch`, `scripts.cheatsheet`, `scripts.wallpicker`, `scripts.wallpaperRestore`
- Helpers, local to `home/hyprland.nix`:
  - `exec = cmd: "hl.dsp.exec_cmd(${builtins.toJSON cmd})"`
  - `bind = key: action: description: { _args = [ key (lib.generators.mkLuaInline action) { inherit description; } ]; }`
  - `bindNoDesc = key: action: { _args = [ key (lib.generators.mkLuaInline action) ]; }`
- `hyprlandService` is unchanged and moves here. It is used for `ashell` and `awww-daemon` only.

Module settings:
- `wayland.windowManager.hyprland`: `enable = true; configType = "lua"; package = null; portalPackage = null; systemd.enable = false;`
- `settings.monitor`: two attrsets, copied verbatim from today: HDMI-A-1 `1920x1080@180.00` at `0x0`, scale 1; eDP-1 `1920x1080@144.00` at `1920x0`, scale 1.2.
- `settings.config`: one attrset merging today's two `hl.config` calls:
  - `autogenerated = false`
  - `general` with `gaps_in = 2.5`, `gaps_out = 5`, `border_size = 2`, `"col.active_border" = "rgb(${palette.purple})"`, `"col.inactive_border" = "rgb(${palette.comment})"`
  - `input` and `xwayland` blocks copied verbatim
  - `scrolling` block copied verbatim
- `settings.bind`: today's 49 binds, in today's order, with today's descriptions.
  - Script paths use `lib.getExe scripts.*`.
  - The workspace binds are `lib.genList` over 1–9, emitting focus and then move for each `i` (as today's loop does), followed by the 0 → "10" pair.
  - `SUPER + N` uses `bindNoDesc` with `"hl.dsp.workspace.toggle_special(\"notepad\")"`.
- `settings.workspace_rule`: `workspace = "special:notepad"`, `on_created_empty = "kitty --class popup-notepad -e nano ${home}/Documents/QuickNotes.md"`.
- `settings.window_rule`: today's popup-notepad rule, with `border_color = "rgb(${palette.purple})"`.
- `settings.on`: `{ _args = [ "hyprland.start" (mkLuaInline "function() hl.exec_cmd(\"systemctl --user start hyprpolkitagent\") hl.exec_cmd(${toJSON (lib.getExe scripts.wallpaperRestore)}) end") ]; }`
- `services.hypridle`: `enable = true; systemdTarget = "wayland-session@hyprland.desktop.target"; settings.listener = [ { timeout = 30; on-timeout = "brightnessctl -s set 10"; on-resume = "brightnessctl -r"; } ];`

- [ ] **Step 1: Write `home/hyprland.nix` and edit `home.nix`.**
- [ ] **Step 2: Check Lua syntax.** Run: `nix eval --raw "$HM.xdg.configFile.\"hypr/hyprland.lua\".text" > $SCRATCH/hyprland.lua && nix shell nixpkgs#lua5_4 -c luac -p $SCRATCH/hyprland.lua`. If that attr path doesn't exist, find the key with `--apply builtins.attrNames` on `xdg.configFile`.
  Expected: exit 0.
- [ ] **Step 3: Check binds and descriptions.**
  Run: `grep -c 'hl.bind(' $SCRATCH/hyprland.lua` → `49`.
  Run: `grep -o '\["description"\] = "[^"]*"' $SCRATCH/hyprland.lua | sed 's/.*= "//;s/"$//'`, then `diff` it against the descriptions in today's file in order, with the loop expanded. If `~/hypr-baseline-binds.json` exists, compare against `jq -r '.[] | select(.has_description) | .description'` from it instead.
  Expected: identical lists.
- [ ] **Step 4: Check escaping and paths.**
  - `grep -F 'Screenshot-$(date +%Y-%m-%d-%H%M%S).png' $SCRATCH/hyprland.lua` → one match.
  - `grep -c '/nix/store/.*-layoutswitch/bin/layoutswitch'` → ≥1.
  - `grep -c '~/.local/bin'` → `0`.
  - `grep -c '/home/mirkolouis/.local'` → `0`.
- [ ] **Step 5: Check the units.**
  Run: `nix eval --json "$HM.systemd.user.services" --apply 's: builtins.mapAttrs (n: v: v.Install.WantedBy or []) (builtins.intersectAttrs { ashell = 0; awww-daemon = 0; hypridle = 0; } s)'`
  Expected: all three are `["wayland-session@hyprland.desktop.target"]`.
  Run: `nix eval --json "$HM.systemd.user.targets" --apply builtins.attrNames`
  Expected: no `hyprland-session`.
  Run: `nix eval --raw "$HM.xdg.configFile.\"hypr/hypridle.conf\".text"`
  Expected: a `listener` block with `timeout = 30`.
- [ ] **Step 6: Hand-off.** Safe to activate. Today's `hyprland.lua` and `hypridle.conf` become `*.bak`. Re-login to Hyprland is needed.

### Task 6: Activate and verify end to end

**Files:**
- Modify: none (fixes only if a check fails)

- [ ] **Step 1: User captures the baseline (if not done yet).** From kitty inside Hyprland, before activating: `hyprctl binds -j > ~/hypr-baseline-binds.json`.
- [ ] **Step 2: User activates.** `nixos-update "hyprland session config via home-manager"`, then logs out of Hyprland and back in.
- [ ] **Step 3: Run the checks** (user runs them in a Hyprland kitty, or Claude runs them via `distrobox-host-exec` if the socket is visible):
  - `hyprctl configerrors` → empty
  - `diff <(jq -r '.[]|select(.has_description).description' ~/hypr-baseline-binds.json) <(hyprctl binds -j | jq -r '.[]|select(.has_description).description')` → empty
  - `systemctl --user is-active ashell awww-daemon hypridle` → `active` ×3
  - `ls ~/.config/hypr/*.bak ~/.config/ashell/*.bak ~/.config/rofi/*.bak` → the old files are present
- [ ] **Step 4: User does the manual checks.**
  - SUPER+SHIFT+L shows a notification, and the ashell layout module flips.
  - ashell shows the window title.
  - SUPER+Y opens the picker; choosing a wallpaper recolors the borders and kitty.
  - SUPER+H opens the cheatsheet; clicking a NixOS command copies it.
  - SUPER+N opens the notepad overlay.
  - Print / SHIFT+Print / CTRL+Print / SUPER+Print take screenshots.
  - SUPER+V opens clipboard history.
- [ ] **Step 5: Check Plasma.** Log into Plasma and run `systemctl --user is-active ashell awww-daemon hypridle` → `inactive` ×3.
- [ ] **Step 6: Spec review.** Run the `spec-reviewer` subagent on the diff (`git -C /etc/nixos diff HEAD~N`) against the spec and this plan. Fix blocking gaps.
- [ ] **Step 7: Report.** Give the user the evidence, plus the follow-ups: delete `~/.local/bin/{layoutswitch,cheatsheet,wallpicker,changetheme,smart_focus}.sh` and the `*.bak` files once happy; refresh the cheatsheet's outdated command descriptions.
