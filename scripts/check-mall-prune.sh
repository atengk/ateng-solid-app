#!/usr/bin/env bash
# ==============================================================================
# EXT:MALL 幂等裁剪校验脚本
#
# - 当前纯会员态（不存在 lib/features/mall）：校验代码与清单零残留商城独占引用；
# - 接入商城后（存在 lib/features/mall）：拷贝至临时目录，移除商城目录、
#   剥离 // === EXT:MALL:START/END === 围栏并校验 flutter analyze --fatal-infos。
#
# @author Ateng
# @since 2026-12-28
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

if [ ! -d "lib/features/mall" ]; then
  echo "[INFO] 当前为纯会员骨架态（未安装 lib/features/mall），校验零残留商城独占引用..."
  if grep -rnE "features/mall/|package:ateng_solid_app/features/mall/" lib test 2>/dev/null; then
    echo "[ERROR] 纯会员态下检测到残留商城源码引用！" >&2
    exit 1
  fi
  if grep -Ev '^[[:space:]]*#' pubspec.yaml | grep -Eq '(^|[^a-zA-Z0-9_])(tobias|share_plus)([^a-zA-Z0-9_]|$)'; then
    echo "[ERROR] 纯会员态下 pubspec.yaml 不应包含商城独占依赖 (tobias / share_plus)！" >&2
    exit 1
  fi
  echo "[OK] 纯会员骨架态零商城残留校验通过。"
  exit 0
fi

echo "[INFO] 检测到 lib/features/mall，正在临时副本执行 EXT:MALL 剥离双态分析校验..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

tar --exclude='./.git' \
    --exclude='./.dart_tool' \
    --exclude='./build' \
    --exclude='./coverage' \
    --exclude='./ios/Pods' \
    --exclude='./android/.gradle' \
    -cf - . | tar -xf - -C "$TMP_DIR"

rm -rf "$TMP_DIR/lib/features/mall" "$TMP_DIR/test/features/mall"

# 剥离 Dart/YAML 内的 EXT:MALL 围栏段
find "$TMP_DIR/lib" "$TMP_DIR/test" -type f -name '*.dart' 2>/dev/null | while IFS= read -r file_path; do
  [ -n "$file_path" ] || continue
  awk '
    /^[ \t]*\/\/[ \t]*===[ \t]*EXT:MALL:START[ \t]*===/ { skip=1; next }
    /^[ \t]*\/\/[ \t]*===[ \t]*EXT:MALL:END[ \t]*===/ { skip=0; next }
    !skip { print }
  ' "$file_path" > "${file_path}.tmp"
  mv "${file_path}.tmp" "$file_path"
done

(
  cd "$TMP_DIR"
  flutter pub get
  flutter analyze --fatal-infos
)
echo "[OK] EXT:MALL 临时副本剥离校验通过。"
