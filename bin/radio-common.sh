# Sourced by the radio-* bash scripts. Sets paths and loads radio.conf.
# RADIO_ROOT: the station folder (audio/, video/, stream/, radio.conf). Default ~/live.
RADIO_ROOT="${RADIO_ROOT:-$HOME/live}"
RADIO_APP="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RADIO_CONF="${RADIO_CONF:-$RADIO_ROOT/radio.conf}"
STREAM="$RADIO_ROOT/stream"
FONTS="$RADIO_APP/assets/fonts"
ICON="$RADIO_APP/assets/icons/film-projector-64.png"

[ -f "$RADIO_CONF" ] || { echo "missing $RADIO_CONF (copy config/radio.conf.example)" >&2; exit 1; }
# Parse KEY=value lines without executing them (values may contain spaces and commas).
while IFS='=' read -r k v; do
  [[ "$k" =~ ^[A-Z_][A-Z0-9_]*$ ]] || continue
  v="${v%\"}"; v="${v#\"}"
  printf -v "$k" '%s' "$v"
done < <(grep -E '^[A-Z_][A-Z0-9_]*=' "$RADIO_CONF")

# On-screen video ID from a file name: strip extension, Pixabay size suffix, "(1080p)".
video_id() {
  local s; s="$(basename "$1")"; s="${s%.*}"
  s="$(sed -E 's/ ?\([0-9]{3,4}p\)$//; s/_(tiny|small|medium|large|hd|sd|original)$//' <<<"$s")"
  printf '%s' "$s"
}
