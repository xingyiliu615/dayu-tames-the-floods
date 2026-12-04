#!/usr/bin/env bash
# F10：把 GitHub 已发布的同一份 APK + .sha256 上传到 Gitee Release。
#
# 用法：
#   GITEE_TOKEN=... GITEE_OWNER=liu-xingyi-starrr GITEE_REPO=dayu-tames-the-floods \
#     bash tool/publish_gitee_release.sh --tag v1.0.0 --apk <path>/DayuZhishui-1.0.0-arm64-v8a.apk
#
#   --dry-run  只打印将要执行的请求，不上传、不读取令牌。
#
# 令牌只从环境变量读取，不写入仓库、不打印。Gitee 匿名 API 约 60 次/小时；
# 附件大小限制以 Gitee 当前配额为准（脚本对 >100 MB 给出警告）。
set -euo pipefail

TAG=""
APK=""
NOTES=""
DRY_RUN=false

usage() {
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --tag) TAG="${2:-}"; shift 2 ;;
    --apk) APK="${2:-}"; shift 2 ;;
    --notes) NOTES="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN=true; shift ;;
    -h|--help) usage 0 ;;
    *) echo "unknown argument: $1" >&2; usage 1 ;;
  esac
done

[ -n "$TAG" ] || { echo "missing --tag" >&2; exit 1; }
[ -n "$APK" ] || { echo "missing --apk" >&2; exit 1; }
[ -f "$APK" ] || { echo "APK not found: $APK" >&2; exit 1; }

VERSION="${TAG#v}"
EXPECTED_NAME="DayuZhishui-${VERSION}-arm64-v8a.apk"
[ "$(basename "$APK")" = "$EXPECTED_NAME" ] || {
  echo "APK name must be $EXPECTED_NAME (got $(basename "$APK"))" >&2
  exit 1
}

OWNER="${GITEE_OWNER:-liu-xingyi-starrr}"
REPO="${GITEE_REPO:-dayu-tames-the-floods}"
API="https://gitee.com/api/v5/repos/${OWNER}/${REPO}"
TOKEN="${GITEE_TOKEN:-}"

if ! $DRY_RUN; then
  [ -n "$TOKEN" ] || { echo "GITEE_TOKEN is required (or use --dry-run)" >&2; exit 1; }
fi

SIZE_MB=$(( $(wc -c < "$APK") / 1024 / 1024 ))
if [ "$SIZE_MB" -gt 100 ]; then
  echo "WARNING: APK is ${SIZE_MB} MB; check Gitee release attachment quota." >&2
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
SHA_FILE="$TMP_DIR/${EXPECTED_NAME}.sha256"
hash="$(sha256sum "$APK" | cut -d' ' -f1 | tr -d '\\')"
printf '%s  %s\n' "$hash" "$(basename "$APK")" > "$SHA_FILE"

print_plan() {
  echo "[dry-run] tag: $TAG"
  echo "[dry-run] release API: $API/releases/tags/$TAG"
  echo "[dry-run] create if missing: POST $API/releases (tag_name=$TAG, target_commitish=main)"
  echo "[dry-run] upload: POST $API/releases/<id>/attach_files"
  echo "[dry-run] asset: $APK"
  echo "[dry-run] checksum: $(cat "$SHA_FILE")"
}

if $DRY_RUN; then
  print_plan
  exit 0
fi

api_get() {
  curl -fsS -G "$1" --data-urlencode "access_token=$TOKEN"
}

api_post() {
  curl -fsS -X POST "$1" \
    --data-urlencode "access_token=$TOKEN" \
    --data-urlencode "tag_name=$TAG" \
    --data-urlencode "target_commitish=main" \
    --data-urlencode "name=$TAG" \
    --data-urlencode "body=$NOTES"
}

release_json="$(api_get "$API/releases/tags/$TAG" 2>/dev/null || true)"
release_id="$(printf '%s' "$release_json" | grep -o '"id":[0-9]*' | head -n1 | cut -d: -f2 || true)"

if [ -z "$release_id" ]; then
  release_json="$(api_post "$API/releases")"
  release_id="$(printf '%s' "$release_json" | grep -o '"id":[0-9]*' | head -n1 | cut -d: -f2 || true)"
  [ -n "$release_id" ] || { echo "could not create Gitee release" >&2; exit 1; }
fi

curl -fsS -X POST "$API/releases/$release_id/attach_files" \
  -F "access_token=$TOKEN" \
  -F "file=@$APK" >/dev/null
curl -fsS -X POST "$API/releases/$release_id/attach_files" \
  -F "access_token=$TOKEN" \
  -F "file=@$SHA_FILE" >/dev/null

echo "OK: uploaded $EXPECTED_NAME and .sha256 to Gitee release $TAG (id=$release_id)"
