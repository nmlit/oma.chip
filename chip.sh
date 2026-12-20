#!/usr/bin/env bash
# oma.chip – styr Ericade Radio-strömmen. Spelaren körs i en egen
# systemd --user-enhet (oma-chip), helt fristående från andra radioplugins,
# så den lever oberoende av omarchy-shell och kan alltid hittas/stoppas via
# enhetsnamnet.
#   chip.sh start|stop|toggle|status|nowplaying
set -euo pipefail

URL="${OMA_CHIP_URL:-https://radio.ericade.net/sc/stream/1/}"
# https först. Misslyckas det direkt faller spelaren automatiskt tillbaka på
# http:// för samma ström, en enda gång. Ingen fallback om URL:en redan är
# http:// eller om OMA_CHIP_FALLBACK_URL är tom. Använder aldrig --tls-verify=no.
FALLBACK_URL="${OMA_CHIP_FALLBACK_URL-${URL/#https:\/\//http://}}"
[[ "$FALLBACK_URL" == "$URL" ]] && FALLBACK_URL=""
# Dör spelaren med fel inom så här många sekunder räknas det som misslyckad start.
FALLBACK_WITHIN="${OMA_CHIP_FALLBACK_WITHIN:-20}"
UNIT="oma-chip"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/oma.chip"
PID_FILE="$STATE_DIR/pid"
NOW_FILE="$STATE_DIR/nowplaying"
RUN_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/oma.chip"
SOCK="$RUN_DIR/mpv.sock"
mkdir -p "$STATE_DIR"
SELF="$(readlink -f "$0")"

player_cmd() {
  local url="$1"
  if command -v mpv >/dev/null 2>&1; then
    mkdir -p "$RUN_DIR"
    PLAYER=(mpv --no-video --no-terminal --really-quiet --audio-client-name=oma.chip
      --input-ipc-server="$SOCK" "$url")
  elif command -v ffplay >/dev/null 2>&1; then
    PLAYER=(ffplay -nodisp -loglevel quiet "$url")
  elif command -v mpg123 >/dev/null 2>&1; then
    PLAYER=(mpg123 -q "$url")
  else
    echo "oma.chip: hittar ingen spelare (mpv, ffplay eller mpg123)" >&2
    exit 1
  fi
}

active() { systemctl --user is-active --quiet "$UNIT.service" 2>/dev/null; }

sync_state() {
  if active; then
    systemctl --user show -p MainPID --value "$UNIT.service" > "$PID_FILE"
    echo playing
  else
    rm -f "$PID_FILE"
    echo stopped
  fi
}

# Körs INUTI systemd-enheten (se start): försöker https och bara om spelaren dör
# med fel inom FALLBACK_WITHIN sekunder körs den en enda gång till med http://.
# Ingen loop. stop stoppar hela enhetens cgroup, och TERM-trappen hindrar att
# reservvägen startas efter ett stopp.
play() {
  local url="$1" fb="${2:-}" within="${3:-20}" rc=0 t0
  trap 'exit 0' TERM INT HUP
  player_cmd "$url"
  if [[ -z "$fb" ]]; then exec "${PLAYER[@]}"; fi
  t0=$SECONDS
  "${PLAYER[@]}" || rc=$?
  if (( rc != 0 && SECONDS - t0 < within )); then
    echo "oma.chip: $url misslyckades (kod $rc) efter $((SECONDS - t0)) s – provar $fb" >&2
    rm -f "$SOCK"
    player_cmd "$fb"
    exec "${PLAYER[@]}"
  fi
  exit "$rc"
}

start() {
  active && { sync_state; return; }
  player_cmd "$URL"   # kontrollerar bara att det finns en spelare (avslutar annars)
  systemctl --user reset-failed "$UNIT.service" >/dev/null 2>&1 || true
  systemd-run --user --quiet --collect --unit="$UNIT" \
    --description="oma.chip stream" \
    -p KillMode=control-group \
    bash "$SELF" _play "$URL" "$FALLBACK_URL" "$FALLBACK_WITHIN"
  sync_state
}

stop() {
  systemctl --user stop "$UNIT.service" >/dev/null 2>&1 || true
  rm -f "$SOCK" "$NOW_FILE"
  sync_state
}

# Låttitel som spelas just nu från strömmens egen ICY-metadata via mpv:s IPC-socket.
icy_title() {
  active && [[ -S "$SOCK" ]] && command -v socat >/dev/null || return 1
  printf '%s\n' '{"command":["get_property","metadata"]}' |
    timeout 2 socat -t1 - "UNIX-CONNECT:$SOCK" 2>/dev/null |
    jq -r 'select(.error=="success") | .data["icy-title"] // empty' 2>/dev/null | head -n1
}

nowplaying() {
  local t
  t="$(icy_title || true)"
  t="${t#"${t%%[![:space:]]*}"}"
  t="${t%"${t##*[![:space:]]}"}"
  if [[ -n "$t" ]]; then
    [[ "$(cat "$NOW_FILE" 2>/dev/null)" == "$t" ]] || printf '%s\n' "$t" > "$NOW_FILE"
  else
    t="$(cat "$NOW_FILE" 2>/dev/null || true)"
  fi
  printf '%s\n' "$t"
}

case "${1:-status}" in
  _play) shift; play "$@" ;;
  start) start ;;
  stop) stop ;;
  toggle) if active; then stop; else start; fi ;;
  status) sync_state ;;
  nowplaying) nowplaying ;;
  *) echo "Användning: chip.sh start|stop|toggle|status|nowplaying" >&2; exit 2 ;;
esac
