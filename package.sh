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

# 定位 fnpack：优先 PATH，其次常见的本地缓存位置（历史上 fnpack 常驻缓存
# 但不在 PATH，导致这里静默落入无证书兜底打包）。
FNPACK="${FNPACK:-$(command -v fnpack || true)}"
if [ -z "$FNPACK" ]; then
  for candidate in "$HOME/.cache/magpie-fpk"/fnpack-* /tmp/fnpack-*; do
    if [ -x "$candidate" ] && [ ! -d "$candidate" ]; then
      FNPACK="$candidate"
      break
    fi
  done
fi
[ -n "$FNPACK" ] || {
  echo "未找到 fnpack；请安装 fnpack 并用 fnpack cert import 导入开发者证书后再打包" >&2
  exit 1
}

# 必须使用开发者证书签名：未导入证书时 fnpack 会拒绝签名，这里提前给出明确提示，
# 避免再产出无法上架/无法安装的未签名包。
if ! "$FNPACK" cert status 2>/dev/null | grep -q 'certificate is ready'; then
  echo "fnpack 未配置开发者证书；请先执行 fnpack cert import -key <key> -crt <crt>" >&2
  exit 1
fi

rm -f "$ROOT/$APP.fpk"
(cd "$ROOT" && "$FNPACK" build --directory "$APP")
mv -f "$ROOT/$APP.fpk" "$OUT"

echo "已生成 $OUT"
