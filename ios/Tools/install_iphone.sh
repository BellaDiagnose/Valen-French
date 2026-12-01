#!/bin/sh
# 取 GitHub Release 里最新的 unsigned ipa，用本机 Apple ID 签名并装到已连接的 iPhone。
#
# 用法：
#   ./ios/Tools/install_iphone.sh                # 自动选第一台 USB 设备
#   ./ios/Tools/install_iphone.sh <udid>         # 指定设备
#
# 前置：xtool auth login 已登录（免费 Apple ID 可用，证书 7 天有效，过期后重跑本脚本）。
set -eu

REPO="BellaDiagnose/Valen-French"
ASSET="ValenFrench-unsigned.ipa"
XT_BIN="${XT_BIN:-/Applications/xtool.app/Contents/Resources/bin/xtool}"
OUT_DIR="$(cd "$(dirname "$0")/.." && pwd)/build-out"
API="https://api.github.com/repos/${REPO}/releases"

[ -x "$XT_BIN" ] || { echo "找不到 xtool：$XT_BIN" >&2; exit 1; }

UDID="${1:-}"
if [ -z "$UDID" ]; then
  UDID="$("$XT_BIN" devices --usb --no-wait | head -1 | awk -F': ' '{print $2}')"
  [ -n "$UDID" ] || { echo "没有检测到 USB 连接的 iPhone（需解锁并信任本机）" >&2; exit 1; }
fi
echo "→ 设备 $UDID"

# 取最新的、带 ipa 附件的 release（tag 形如 ios-v0.1.1）
url=$(curl -s "$API" | python3 -c '
import sys, json
data = json.load(sys.stdin)
for rel in data:                       # API 已按创建时间倒序
    for a in rel.get("assets", []):
        if a["name"] == "'"$ASSET"'":
            print(a["url"]); raise SystemExit
raise SystemExit("no ipa asset found")
') || { echo "Release 里找不到 $ASSET" >&2; exit 1; }

mkdir -p "$OUT_DIR"
echo "→ 下载 $ASSET"
# -f：release 尚未上传完成时立即失败，绝不把上一版残留的 ipa 当成本次产物去签名。
# 先删除旧文件，避免 curl 中途失败后旧包留在原地被误用。
rm -f "$OUT_DIR/$ASSET"
curl -sSLf -H "Accept: application/octet-stream" -o "$OUT_DIR/$ASSET" "$url" \
  || { echo "下载失败：release 资产可能尚未就绪，稍后重试" >&2; exit 1; }
ls -lh "$OUT_DIR/$ASSET" | awk '{print "  " $5, $9}'
VERSION=$(unzip -p "$OUT_DIR/$ASSET" Payload/ValenFrench.app/Info.plist 2>/dev/null \
  | python3 -c 'import sys,plistlib; d=plistlib.loads(sys.stdin.buffer.read()); print(d.get("CFBundleShortVersionString","?"), "build", d.get("CFBundleVersion","?"))' 2>/dev/null) \
  || { echo "ipa 不完整或 Info.plist 无法解析" >&2; exit 1; }
echo "  → 实际版本 $VERSION"

# 本机 Hy4 Key 注入：Key 只存在 gitignore 的本地文件，绝不进公开仓库 / CI / ipa 产物。
# 运行时 CoachService 读 Info.plist 的 CoachAPIKey，用户设置页保存的值优先级更高。
KEY_FILE="$(cd "$(dirname "$0")" && pwd)/.coach-key"
INSTALL_IPA="$OUT_DIR/$ASSET"
if [ -s "$KEY_FILE" ]; then
  KEY="$(tr -d '\r\n ' < "$KEY_FILE")"
  echo "→ 注入本机 Hy4 Key（来自 $(basename "$KEY_FILE")）"
  # 每次用独立临时目录 / 文件名，避免覆盖旧产物（沙箱环境也允许）
  STAGE="$(mktemp -d "${TMPDIR:-/tmp}/valen-inject.XXXXXX")"
  unzip -q "$OUT_DIR/$ASSET" -d "$STAGE"
  PLIST="$STAGE/Payload/ValenFrench.app/Info.plist"
  [ -f "$PLIST" ] || { echo "ipa 里找不到 Info.plist" >&2; exit 1; }
  /usr/libexec/PlistBuddy -c "Delete :CoachAPIKey" "$PLIST" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :CoachAPIKey string $KEY" "$PLIST"
  INSTALL_IPA="$STAGE/ValenFrench-with-key.ipa"
  (cd "$STAGE" && zip -qry "$INSTALL_IPA" Payload)
else
  echo "→ 未找到本机 Key（ios/Tools/.coach-key），App 内可在「今日方案」设置页填写"
fi

echo "→ 签名并安装"
"$XT_BIN" install --udid "$UDID" "$INSTALL_IPA"
