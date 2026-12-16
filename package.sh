#!/usr/bin/env bash
# 打包飞牛应用包。fnpack 固定输出 <appname>.fpk，而发版包需要带版本号，
# 这里按 manifest 的 version 重命名并覆盖同名旧包——手工 mv 容易漏，
# 漏了就会留下一个不带版本号、无法从文件名判断版本的包。
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="crosspaste"

# 版本号单一来源：飞牛应用包 manifest（与前端 web/package.json 保持一致）
VERSION="$(sed -n 's/^version=//p' "$ROOT/$APP/manifest" | head -n1)"
[ -n "$VERSION" ] || { echo "无法从 $APP/manifest 读取 version" >&2; exit 1; }
OUT="$ROOT/${APP}_v${VERSION}.fpk"

if command -v fnpack >/dev/null 2>&1; then
  rm -f "$ROOT/$APP.fpk"
  (cd "$ROOT" && fnpack build --directory "$APP")
  mv -f "$ROOT/$APP.fpk" "$OUT"
else
  # fnpack 缺失时的等价兜底：按 fnpack 产物结构打包——
  # 根目录平铺 manifest / 生命周期脚本 / 配置 / 向导 / 图标；
  # app.tgz 内含 server、ui（来自 app/）与 config。
  echo "未找到 fnpack，按 fnOS 应用包结构直接打包" >&2
  STAGE="$(mktemp -d)"
  trap 'rm -rf "$STAGE"' EXIT
  mkdir -p "$STAGE/app"
  cp -a "$ROOT/$APP/app/server" "$ROOT/$APP/app/ui" "$STAGE/app/"
  cp -a "$ROOT/$APP/config" "$STAGE/app/"
  tar -czf "$STAGE/app.tgz" -C "$STAGE/app" server ui config
  tar -czf "$OUT" -C "$STAGE" app.tgz -C "$ROOT/$APP" \
    cmd config ICON.PNG ICON_256.PNG manifest wizard
fi

echo "已生成 $OUT"
