#!/usr/bin/env bash
# P2: fail when the forbidden upstream project name appears outside the
# documented GPL-3.0 attribution/licence files.
#
# The search words are assembled from fragments so this script itself does not
# contain the complete name.  GPL-3.0 requires the retained notices listed in
# docs/forbidden-terms-allowed.txt; every other tracked file must be clean.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$ROOT"

P="fl""clash"
Q="fl_""clash"
S="fl"" clash"
R="concord""-net"
PATTERN="$P|$Q|$S|$R"

ALLOW_FILE="docs/forbidden-terms-allowed.txt"
if [ ! -f "$ALLOW_FILE" ]; then
  echo "FAIL: missing $ALLOW_FILE" >&2
  exit 1
fi

allowed_paths=()
while IFS='|' read -r path _reason; do
  case "$path" in
    ""|\#*) continue ;;
  esac
  allowed_paths+=("$path")
done < "$ALLOW_FILE"

exclude_args=(
  ":(exclude)third_party/**"
  ":(exclude)m3_reference/**"
  ":(exclude)build/**"
)
for path in "${allowed_paths[@]}"; do
  exclude_args+=(":(exclude)$path")
done

HITS="$(git grep -I -i -n -E "$PATTERN" -- . "${exclude_args[@]}" || true)"
if [ -n "$HITS" ]; then
  echo "$HITS"
  echo "FAIL: forbidden project name found outside the GPL-3.0 allowlist" >&2
  echo "      update docs/forbidden-terms-allowed.txt only for required notices" >&2
  exit 1
fi

ALLOWED_HITS="$(git grep -I -i -n -E "$PATTERN" -- "${allowed_paths[@]}" || true)"
ALLOWED_COUNT="$(printf '%s\n' "$ALLOWED_HITS" | sed '/^$/d' | wc -l | tr -d ' ')"
echo "OK: 0 forbidden hits outside allowlist; required GPL-3.0 attribution hits: $ALLOWED_COUNT"
