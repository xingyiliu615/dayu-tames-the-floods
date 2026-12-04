#!/usr/bin/env bash
# R1 改名检查：扫描仓库内是否还残留「旧包名 / 旧 Dart 包名 / 上游标识 / 旧品牌」。
#
# 禁用串：
#   1. com.water.widget / com/water/widget  旧 applicationId、namespace、包路径
#   2. water_widget                         旧 Dart 包名与旧标识
#   3. life-798                             上游仓库名
#   4. life798                              上游仓库名的紧凑写法（仅按“独立单词”匹配；
#                                           慧生活客户端协议串 "Android_ilife798_3.1.9"
#                                           属于服务端约定的功能串，不算，见 PROGRESS R1）
#   5. nocookies111                         上游作者
#   6. WaterWidget                          旧品牌（仅按“独立单词”匹配；
#                                           WaterWidgetProvider 等类名不算）
#
# 扫描范围：git 跟踪的文件 + 未忽略的新文件（构建产物、secrets.properties 由 .gitignore 排除）。
# 范围排除：legacy/（上游 Compose 基线，保留旧包名才能继续逐字节对照，见 PROGRESS R1）、
#           third_party/、m3_reference/。
# 白名单：docs/rename-allowed.txt，逐行「路径|理由」；每行必须写理由，路径必须存在。
#
# 用法：bash flutter_app/tool/check_rename.sh
# 退出码：0 = 无残留；1 = 有残留或白名单不合法。
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

WL_FILE="docs/rename-allowed.txt"
fail=0

declare -A WL=()
declare -A WL_REASON=()

if [ ! -f "$WL_FILE" ]; then
  echo "ERROR: 缺少白名单文件 $WL_FILE" >&2
  exit 1
fi

while IFS= read -r raw || [ -n "$raw" ]; do
  line="${raw%$'\r'}"
  [ -z "${line//[[:space:]]/}" ] && continue
  case "$line" in \#*) continue ;; esac
  if [[ "$line" != *"|"* ]]; then
    echo "ERROR: $WL_FILE 行格式应为「路径|理由」：$line" >&2
    fail=1
    continue
  fi
  path="${line%%|*}"
  reason="${line#*|}"
  if [ -z "$path" ] || [ -z "${reason//[[:space:]]/}" ]; then
    echo "ERROR: $WL_FILE 白名单项缺路径或理由：$line" >&2
    fail=1
    continue
  fi
  if [ ! -e "$path" ]; then
    echo "ERROR: $WL_FILE 白名单路径不存在：$path" >&2
    fail=1
    continue
  fi
  WL["$path"]=1
  WL_REASON["$path"]="$reason"
done < "$WL_FILE"

PATTERNS=(
  'com\.water\.widget'
  'com/water/widget'
  'water_widget'
  'life-798'
  '(^|[^[:alnum:]_])life798([^[:alnum:]_]|$)'
  'nocookies111'
  '(^|[^[:alnum:]_])WaterWidget([^[:alnum:]_]|$)'
)

hits=0
declare -A hit_files=()

for pat in "${PATTERNS[@]}"; do
  while IFS= read -r hit || [ -n "$hit" ]; do
    [ -z "$hit" ] && continue
    if [[ "$hit" =~ ^([^:]+):([0-9]+):(.*)$ ]]; then
      file="${BASH_REMATCH[1]}"
      lineno="${BASH_REMATCH[2]}"
      text="${BASH_REMATCH[3]}"
    else
      file="$hit"
      lineno="?"
      text=""
    fi
    if [ -n "${WL[$file]:-}" ]; then
      hit_files["$file"]=1
      continue
    fi
    hits=$((hits + 1))
    echo "  ${file}:${lineno}  [/${pat}/]  ${text}" >&2
  done < <(git grep --untracked -n -I -E -e "$pat" -- . ':(exclude)legacy' ':(exclude)third_party' ':(exclude)m3_reference' 2>/dev/null || true)
done

if [ "$fail" -ne 0 ] || [ "$hits" -ne 0 ]; then
  echo "" >&2
  echo "check_rename: FAILED（${hits} 处残留；白名单豁免 ${#hit_files[@]} 个文件）" >&2
  exit 1
fi

echo "check_rename: OK（0 处残留；白名单豁免 ${#WL[@]} 个文件，见 ${WL_FILE}）"
