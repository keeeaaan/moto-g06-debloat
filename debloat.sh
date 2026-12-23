#!/usr/bin/env bash
# Moto G06 debloat — no root, per-user pm uninstall with disable-user fallback.
#
# Default mode is a dry run. Pass --apply to actually change the phone.
set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT_DIR/lib/common.sh"

LIST="$ROOT_DIR/lists/heavy.tsv"
USER_ID=0
APPLY=0
FORCE="${FORCE:-0}"
SERIAL="${ANDROID_SERIAL:-${SERIAL:-}}"

usage() {
  cat <<'EOF'
Usage: ./debloat.sh [options]

Without --apply this is a dry run: it only shows what would happen.

Options:
  --apply              Actually uninstall / disable the packages
  --dry-run            Show what would be done (default)
  --user N             Android user id to debloat (default: 0 = Owner)
  --serial ID          ADB serial to use when multiple devices are connected
  --list FILE          Package list to use (default: lists/heavy.tsv)
  --force              Skip the Moto G06 model check
  -h, --help           Show this help

With --apply, a TSV log is written to logs/debloat-<timestamp>.tsv and copied
to logs/latest.tsv. Use ./restore.sh to undo it.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) APPLY=1 ;;
    --dry-run) APPLY=0 ;;
    --user)
      shift; [ $# -gt 0 ] || die "--user needs a value"; USER_ID="$1" ;;
    --user=*) USER_ID="${1#*=}" ;;
    --serial)
      shift; [ $# -gt 0 ] || die "--serial needs a value"; SERIAL="$1" ;;
    --serial=*) SERIAL="${1#*=}" ;;
    --list)
      shift; [ $# -gt 0 ] || die "--list needs a file"; LIST="$1" ;;
    --list=*) LIST="${1#*=}" ;;
    --force) FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

case "$USER_ID" in
  ''|*[!0-9]*) die "--user must be a numeric Android user id (see: adb shell pm list users)" ;;
esac
[ -f "$LIST" ] || die "list file not found: $LIST"

resolve_device
check_moto_g06
check_user_exists "$USER_ID"

# Packages that must never be removed by this script (boot-critical / OS plumbing / RRO overlays).
# See AGENTS.md and README "Never uninstall these". Dry runs mark them REFUSED; --apply skips them.
PROTECTED_RE='^(com\.android\.devicelockcontroller|com\.(google\.)?android\.sdksandbox)$|overlay|^android\.auto_generated_rro_product__$|^com\.android\.(systemui|settings|providers\.settings|phone|shell|packageinstaller|webview|networkstack|networkstack\.tethering|ext\.services|cellbroadcastreceiver|cellbroadcastservice)$|^com\.google\.android\.(permissioncontroller|providers\.media\.module|networkstack.*|packageinstaller|webview|ext\.services|ext\.shared|cellbroadcastreceiver|cellbroadcastservice|captiveportallogin|photopicker|documentsui|appsearch\.apk|modulemetadata|wifi\.dialog|setupwizard)$|^com\.google\.(mainline\.telemetry|cellbroadcastuiresoverlay)$'

MODEL=$(adb_cmd shell getprop ro.product.model </dev/null 2>/dev/null | tr -d '\r')
CODENAME=$(adb_cmd shell getprop ro.product.device </dev/null 2>/dev/null | tr -d '\r')
BUILD=$(adb_cmd shell getprop ro.build.display.id </dev/null 2>/dev/null | tr -d '\r')

# Packages currently installed for the target user.
INSTALLED=$(adb_cmd shell pm list packages --user "$USER_ID" </dev/null 2>/dev/null | tr -d '\r' | sed 's/^package://' | sort)

if [ "$APPLY" -eq 1 ]; then
  mkdir -p "$ROOT_DIR/logs"
  STAMP=$(date +%Y%m%d-%H%M%S)
  LOG="$ROOT_DIR/logs/debloat-$STAMP.tsv"
  {
    printf '# moto-g06-debloat log\n'
    printf '# date: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
    printf '# device: %s (%s)\n' "$MODEL" "$CODENAME"
    printf '# build: %s\n' "$BUILD"
    printf '# user: %s\n' "$USER_ID"
    printf '# list: %s\n' "$LIST"
    printf '# status\tpackage\tgroup\tnote\n'
  } > "$LOG"
  printf 'Target user: %s   log: %s\n' "$USER_ID" "${LOG#"$ROOT_DIR"/}"
else
  printf 'Target user: %s   list: %s\n' "$USER_ID" "${LIST#"$ROOT_DIR"/}"
  printf 'DRY RUN — nothing will be changed. Re-run with --apply to execute.\n'
fi

TOTAL=0
TOUCH=0
REMOVED=0
DISABLED=0
FAILED=0
SKIPPED=0
REFUSED=0

while IFS=$'\t' read -r raw_pkg group note; do
  # Skip blank lines, comments and malformed rows.
  raw_pkg=$(printf '%s' "$raw_pkg" | tr -d '\r')
  case "$raw_pkg" in ''|\#*) continue ;; esac
  PKG=$(printf '%s' "$raw_pkg" | tr -d '[:space:]')
  [ -n "$PKG" ] || continue
  GROUP=$(clean_field "${group:-unknown}")
  NOTE=$(clean_field "${note:-}")

  TOTAL=$((TOTAL + 1))

  # Hard safety guard: never remove boot-critical / OS / overlay packages (see AGENTS.md).
  if printf '%s\n' "$PKG" | grep -qE "$PROTECTED_RE"; then
    REFUSED=$((REFUSED + 1))
    printf '  REFUSED  %-45s (protected / boot-critical — see AGENTS.md)\n' "$PKG"
    [ "$APPLY" -eq 1 ] && printf 'REFUSED\t%s\t%s\t%s\n' "$PKG" "$GROUP" "$NOTE" >> "$LOG"
    continue
  fi

  if ! printf '%s\n' "$INSTALLED" | grep -qx "$PKG"; then
    SKIPPED=$((SKIPPED + 1))
    printf '  skip     %-45s (not installed for user %s)\n' "$PKG" "$USER_ID"
    [ "$APPLY" -eq 1 ] && printf 'SKIPPED\t%s\t%s\t%s\n' "$PKG" "$GROUP" "$NOTE" >> "$LOG"
    continue
  fi

  TOUCH=$((TOUCH + 1))

  if [ "$APPLY" -eq 0 ]; then
    printf '  would rm %-45s [%s] %s\n' "$PKG" "$GROUP" "$NOTE"
    continue
  fi

  OUT=$(adb_cmd shell pm uninstall -k --user "$USER_ID" "$PKG" </dev/null 2>&1 | tr -d '\r')
  if printf '%s\n' "$OUT" | grep -q '^Success'; then
    STATUS=REMOVED
    REMOVED=$((REMOVED + 1))
  else
    # Protected system packages often reject uninstall but allow disable-user.
    OUT2=$(adb_cmd shell pm disable-user --user "$USER_ID" "$PKG" </dev/null 2>&1 | tr -d '\r')
    if printf '%s\n' "$OUT2" | grep -qi 'new state: disabled'; then
      STATUS=DISABLED
      DISABLED=$((DISABLED + 1))
    else
      STATUS=FAILED
      FAILED=$((FAILED + 1))
    fi
  fi

  printf '  %-8s %-45s [%s]\n' "$STATUS" "$PKG" "$GROUP"
  printf '%s\t%s\t%s\t%s\n' "$STATUS" "$PKG" "$GROUP" "$NOTE" >> "$LOG"
done < "$LIST"

printf '\n'
if [ "$APPLY" -eq 0 ]; then
  printf 'Dry run complete: %s in list, %s would be removed, %s refused (protected), %s not installed for user %s.\n' \
    "$TOTAL" "$TOUCH" "$REFUSED" "$SKIPPED" "$USER_ID"
  printf 'Run again with --apply to debloat. Back up your data first; you accept the risk.\n'
else
  cp "$LOG" "$ROOT_DIR/logs/latest.tsv"
  printf 'Done: %s removed, %s disabled, %s failed, %s refused (protected), %s skipped (not installed) of %s listed.\n' \
    "$REMOVED" "$DISABLED" "$FAILED" "$REFUSED" "$SKIPPED" "$TOTAL"
  printf 'Log: %s\n' "${LOG#"$ROOT_DIR"/}"
  if [ "$FAILED" -gt 0 ]; then
    printf 'Packages marked FAILED are protected by the system and were left untouched; this is normal for e.g. com.motorola.paks.\n'
  fi
  printf 'Undo with: ./restore.sh\n'
fi
