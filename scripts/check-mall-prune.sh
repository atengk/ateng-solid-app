#!/usr/bin/env bash
# ==============================================================================
# EXT:MALL 幂等裁剪校验脚本
#
# - 当前纯会员态（不存在 lib/features/mall）：校验代码、测试与清单零残留商城独占引用；
# - 接入商城后（存在 lib/features/mall）：拷贝至临时目录，移除商城源码/测试/真连冒烟、
#   剥离 Dart 与 pubspec.yaml 的 EXT:MALL 围栏、扫描零残留并校验
#   flutter analyze --fatal-infos 与纯会员单测（支持 SKIP_PRUNE_TESTS=1 跳过单测）。
#
# @author Ateng
# @since 2026-12-28
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

verify_no_mall_residuals() {
  local target_dir="$1"
  local pkg_name=""
  if [ -f "$target_dir/pubspec.yaml" ]; then
    pkg_name="$(awk '/^name:[[:space:]]*/ {print $2; exit}' "$target_dir/pubspec.yaml" | tr -d '\r'\''"')"
  fi
  if [ -z "$pkg_name" ]; then
    echo "[ERROR] 无法从 $target_dir/pubspec.yaml 解析 Dart 包名！" >&2
    return 1
  fi
  if [ -e "$target_dir/test/live/live_mall_smoke_test.dart" ]; then
    echo "[ERROR] 检测到残留商城真连冒烟测试：test/live/live_mall_smoke_test.dart" >&2
    return 1
  fi
  if grep -rnE "features/mall/|package:${pkg_name}/features/mall/|package:tobias/|package:share_plus/" "$target_dir/lib" "$target_dir/test" 2>/dev/null; then
    echo "[ERROR] 检测到残留商城源码或独占插件引用！" >&2
    return 1
  fi
  if grep -Ev '^[[:space:]]*#' "$target_dir/pubspec.yaml" | grep -Eq '(^|[^a-zA-Z0-9_])(tobias|share_plus)([^a-zA-Z0-9_]|$)'; then
    echo "[ERROR] pubspec.yaml 不应保留商城独占依赖 (tobias / share_plus)！" >&2
    return 1
  fi
}

if [ ! -d "lib/features/mall" ]; then
  echo "[INFO] 当前为纯会员骨架态（未安装 lib/features/mall），校验零残留商城独占引用..."
  verify_no_mall_residuals "."
  echo "[OK] 纯会员骨架态零商城残留校验通过。"
  exit 0
fi

echo "[INFO] 检测到 lib/features/mall，正在临时副本执行 EXT:MALL 剥离双态校验..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

tar --exclude='./.git' \
    --exclude='./.dart_tool' \
    --exclude='./build' \
    --exclude='./coverage' \
    --exclude='./ios/Pods' \
    --exclude='./android/.gradle' \
    -cf - . | tar -xf - -C "$TMP_DIR"

rm -rf "$TMP_DIR/lib/features/mall" "$TMP_DIR/test/features/mall" "$TMP_DIR/test/live/live_mall_smoke_test.dart"

# 剥离 Dart 源码与测试内的 // === EXT:MALL:START/END === 围栏段
find "$TMP_DIR/lib" "$TMP_DIR/test" -type f -name '*.dart' 2>/dev/null | while IFS= read -r file_path; do
  [ -n "$file_path" ] || continue
  awk '
    /^[ \t]*\/\/[ \t]*===[ \t]*EXT:MALL:START[ \t]*===/ { skip=1; next }
    /^[ \t]*\/\/[ \t]*===[ \t]*EXT:MALL:END[ \t]*===/ { skip=0; next }
    !skip { print }
  ' "$file_path" > "${file_path}.tmp"
  mv "${file_path}.tmp" "$file_path"
done

# 剥离 pubspec.yaml 内的 # === EXT:MALL:START/END === 围栏段
if [ -f "$TMP_DIR/pubspec.yaml" ]; then
  awk '
    /^[ \t]*#[ \t]*===[ \t]*EXT:MALL:START[ \t]*===/ { skip=1; next }
    /^[ \t]*#[ \t]*===[ \t]*EXT:MALL:END[ \t]*===/ { skip=0; next }
    !skip { print }
  ' "$TMP_DIR/pubspec.yaml" > "$TMP_DIR/pubspec.yaml.tmp"
  mv "$TMP_DIR/pubspec.yaml.tmp" "$TMP_DIR/pubspec.yaml"
fi

# 剥离后在临时副本执行零残留扫描
verify_no_mall_residuals "$TMP_DIR"

(
  cd "$TMP_DIR"
  flutter pub get
  flutter analyze --fatal-infos
  if [ "${SKIP_PRUNE_TESTS:-0}" = "1" ]; then
    echo "[INFO] SKIP_PRUNE_TESTS=1，已跳过临时副本纯会员单测执行。"
  else
    flutter test --exclude-tags live-backend
  fi
)
echo "[OK] EXT:MALL 临时副本剥离校验通过。"
