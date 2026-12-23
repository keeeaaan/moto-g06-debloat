#!/usr/bin/env bash
# Optional speed-up: shorten system animations. Purely cosmetic, fully reversible.
set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT_DIR/lib/common.sh"

MODE="apply"
SERIAL="${ANDROID_SERIAL:-${SERIAL:-}}"

usage() {
  cat <<'EOF'
Usage: ./tweaks.sh [--apply | --revert | --show] [--serial ID]

  --apply   Set window/transition/animator scales to 0.5x (default)
  --revert  Set them back to 1.0x (Android default)
  --show    Print the current values

This only changes three global settings. No packages are touched.
Revert from the phone via Settings > System > Developer options if you prefer.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) MODE="apply" ;;
    --revert) MODE="revert" ;;
    --show) MODE="show" ;;
    --serial)
      shift; [ $# -gt 0 ] || die "--serial needs a value"; SERIAL="$1" ;;
    --serial=*) SERIAL="${1#*=}" ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

resolve_device

KEYS="window_animation_scale transition_animation_scale animator_duration_scale"

show_values() {
  local k v
  for k in $KEYS; do
    v=$(adb_cmd shell settings get global "$k" </dev/null 2>/dev/null | tr -d '\r')
    printf '  %-28s %s\n' "$k" "${v:-null}"
  done
}

if [ "$MODE" = "show" ]; then
  printf 'Animation scales:\n'
  show_values
  exit 0
fi

if [ "$MODE" = "apply" ]; then
  VALUE="0.5"
  printf 'Setting animation scales to 0.5x...\n'
else
  VALUE="1.0"
  printf 'Restoring animation scales to 1.0x...\n'
fi

for k in $KEYS; do
  adb_cmd shell settings put global "$k" "$VALUE" </dev/null || die "failed to set $k"
done

printf 'Current values:\n'
show_values
