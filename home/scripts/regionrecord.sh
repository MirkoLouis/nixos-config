# Region screen recorder toggle (SUPER + SHIFT + R): first press drag-selects
# an area with slurp and records only that area with gpu-screen-recorder (one
# encode, no cropping later); second press stops and saves. Desktop audio and
# the mic go to separate audio tracks (one track per -a), so the mic can be
# dropped later in HandBrake.
# Provided by the Nix preamble: VIDEO_DIR.
# gpu-screen-recorder comes from the system PATH (programs.gpu-screen-recorder
# sets up the capability wrapper for its KMS capture helper).

PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/regionrecord.pid"
ERR_LOG="${XDG_RUNTIME_DIR:-/tmp}/regionrecord.log"

# Error handler: critical notification, then stop
fail() {
  notify-send -u critical "Region Recording" "$1"
  exit 1
}

# True if the PID file points at a live gpu-screen-recorder started by us
# (guards against a stale file whose PID got reused by another process).
# Checks the command line, not /proc/<pid>/comm: the Nix wrapper execs
# .gpu-screen-recorder-wrapped, whose comm is truncated to ".gpu-screen-rec"
recording_running() {
  local pid
  [[ -f "$PID_FILE" ]] || return 1
  pid=$(< "$PID_FILE")
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  [[ "$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)" == *gpu-screen-recorder* ]]
}

# ── 1. Second press: stop the running recording (SIGINT saves the file) ─────
# The first instance is still waiting on it and sends the "Saved" notification.
if recording_running; then
  kill -INT "$(< "$PID_FILE")"
  exit 0
fi

# ── 2. First press: pick the region (Escape in slurp → do nothing) ──────────
REGION=$(slurp -f "%wx%h+%x+%y") || exit 0

# Only pass a well-formed WxH+X+Y on to the recorder
if [[ ! "$REGION" =~ ^[0-9]+x[0-9]+\+-?[0-9]+\+-?[0-9]+$ ]]; then
  fail "Unexpected region from slurp: $REGION"
fi

# ── 3. Record (same date scheme as screenshots) ──────────────────────────────
mkdir -p "$VIDEO_DIR"
OUTPUT="$VIDEO_DIR/Recording-$(date +%Y-%m-%d-%H%M%S).mp4"

# Job control on: without it, bash starts background jobs with SIGINT
# ignored, and the stop signal from the second press would never arrive
set -m
gpu-screen-recorder -w region -region "$REGION" -f 60 \
  -a default_output -a default_input \
  -o "$OUTPUT" 2> "$ERR_LOG" &
RECORDER_PID=$!
echo "$RECORDER_PID" > "$PID_FILE"
trap 'rm -f "$PID_FILE"' EXIT
notify-send "Region Recording" "Recording $REGION, press SUPER + SHIFT + R to stop"

# ── 4. Wait for the stop (second press) and report the result ───────────────
# gpu-screen-recorder exits 0 after SIGINT once the file is finalized
if wait "$RECORDER_PID"; then
  notify-send "Region Recording" "Saved to $OUTPUT"
else
  fail "Recording failed: $(tail -n 3 "$ERR_LOG")"
fi
