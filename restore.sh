#!/usr/bin/env bash
# Undo a moto-g06-debloat run: reinstall packages for a user and re-enable them.
set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT_DIR/lib/common.sh"

USER_ID=0
SOURCE_LOG=""
SOURCE_LIST=""
SINGLE_MODE=0
DRY_RUN=0
SERIAL="${ANDROID_SERIAL:-${SERIAL:-}}"
PKG_FILE="$(mktemp "${TMPDIR:-/tmp}/moto-g06-restore.XXXXXX")"
trap 'rm -f "$PKG_FILE"' EXIT

usage() {
  cat <<'EOF'
Usage: ./restore.sh [options] [LOG]

Restores packages removed or disabled by debloat.sh. With no arguments it uses
the newest log in logs/ (logs/latest.tsv).

Options:
  -p, --package PKG    Restore a single package (can be repeated)
  --log FILE           Restore everything recorded as REMOVED/DISABLED in FILE
  --list FILE          Restore every package listed in a list file (e.g. lists/heavy.tsv)
  --user N             Android user id (default: 0 = Owner)
  --serial ID          ADB serial when multiple devices are connected
  --dry-run            Print what would be restored without changing the phone
  -h, --help           Show this help

Examples:
  ./restore.sh
  ./restore.sh -p com.google.android.apps.photos
  ./restore.sh --list lists/heavy.tsv
  ./restore.sh logs/debloat-20261223-183000.tsv
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    -p|--package)
      shift; [ $# -gt 0 ] || die "--package needs a value"
      printf '%s\n' "$1" >> "$PKG_FILE"; SINGLE_MODE=1 ;;
    --package=*) printf '%s\n' "${1#*=}" >> "$PKG_FILE"; SINGLE_MODE=1 ;;
    --log)
      shift; [ $# -gt 0 ] || die "--log needs a file"; SOURCE_LOG="$1" ;;
    --log=*) SOURCE_LOG="${1#*=}" ;;
    --list)
      shift; [ $# -gt 0 ] || die "--list needs a file"; SOURCE_LIST="$1" ;;
    --list=*) SOURCE_LIST="${1#*=}" ;;
    --user)
      shift; [ $# -gt 0 ] || die "--user needs a value"; USER_ID="$1" ;;
    --user=*) USER_ID="${1#*=}" ;;
    --serial)
      shift; [ $# -gt 0 ] || die "--serial needs a value"; SERIAL="$1" ;;
    --serial=*) SERIAL="${1#*=}" ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) usage >&2; die "unknown option: $1" ;;
    *)
      [ -z "$SOURCE_LOG" ] || die "unexpected argument: $1"
      SOURCE_LOG="$1" ;;
  esac
  shift
done

case "$USER_ID" in
  ''|*[!0-9]*) die "--user must be a numeric Android user id (see: adb shell pm list users)" ;;
esac

if [ "$SINGLE_MODE" -eq 0 ]; then
  if [ -n "$SOURCE_LIST" ] && [ -n "$SOURCE_LOG" ]; then
    die "use either --list or --log, not both"
  fi
  if [ -n "$SOURCE_LIST" ]; then
    [ -f "$SOURCE_LIST" ] || die "list file not found: $SOURCE_LIST"
    awk -F'\t' '!/^#/ && $1 != "" {gsub(/\r$/, "", $1); gsub(/^[ \t]+|[ \t]+$/, "", $1); print $1}' "$SOURCE_LIST" > "$PKG_FILE"
  else
    if [ -z "$SOURCE_LOG" ]; then
      SOURCE_LOG="$ROOT_DIR/logs/latest.tsv"
      if [ ! -f "$SOURCE_LOG" ]; then
        # Fall back to the newest timestamped log.
        SOURCE_LOG=$(ls -t "$ROOT_DIR"/logs/debloat-*.tsv 2>/dev/null | head -1)
      fi
    fi
    [ -n "$SOURCE_LOG" ] && [ -f "$SOURCE_LOG" ] || die "no log found in logs/. Pass --log FILE, --list FILE or --package PKG."
    awk -F'\t' '$1 == "REMOVED" || $1 == "DISABLED" {print $2}' "$SOURCE_LOG" > "$PKG_FILE"
  fi
fi

[ -s "$PKG_FILE" ] || die "nothing to restore"

resolve_device
check_user_exists "$USER_ID"

TOTAL=0
RESTORED=0
ALREADY=0
FAILED=0

while IFS= read -r raw_pkg; do
  PKG=$(printf '%s' "$raw_pkg" | tr -d '[:space:]')
  [ -n "$PKG" ] || continue
  TOTAL=$((TOTAL + 1))

  if adb_cmd shell pm list packages --user "$USER_ID" </dev/null 2>/dev/null | tr -d '\r' | grep -qx "package:$PKG"; then
    ALREADY=$((ALREADY + 1))
    printf '  present  %s\n' "$PKG"
    continue
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    printf '  would restore %s\n' "$PKG"
    continue
  fi

  OUT=$(adb_cmd shell pm install-existing --user "$USER_ID" "$PKG" </dev/null 2>&1 | tr -d '\r')
  # Restoring can bring the package back in a disabled state; make sure it is enabled.
  adb_cmd shell pm enable --user "$USER_ID" "$PKG" </dev/null >/dev/null 2>&1

  if adb_cmd shell pm list packages --user "$USER_ID" </dev/null 2>/dev/null | tr -d '\r' | grep -qx "package:$PKG"; then
    RESTORED=$((RESTORED + 1))
    printf '  restored %s\n' "$PKG"
  else
    FAILED=$((FAILED + 1))
    printf '  failed   %s  (%s)\n' "$PKG" "$(printf '%s' "$OUT" | tr '\n' ' ' | cut -c1-120)"
  fi
done < "$PKG_FILE"

printf '\n'
if [ "$DRY_RUN" -eq 1 ]; then
  printf 'Dry run complete: %s package(s) checked.\n' "$TOTAL"
else
  printf 'Done: %s restored, %s already present, %s failed of %s.\n' "$RESTORED" "$ALREADY" "$FAILED" "$TOTAL"
fi
