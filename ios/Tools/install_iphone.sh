#!/bin/sh







set -eu

REPO="BellaDiagnose/Valen-French"
ASSET="ValenFrench-unsigned.ipa"
XT_BIN="${XT_BIN:-/Applications/xtool.app/Contents/Resources/bin/xtool}"
OUT_DIR="$(cd "$(dirname "$0")/.." && pwd)/build-out"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DOWNLOAD="https://github.com/${REPO}/releases/download"

[ -x "$XT_BIN" ] || { echo "找不到 xtool：$XT_BIN" >&2; exit 1; }

UDID="${1:-}"
if [ -z "$UDID" ]; then
  UDID="$("$XT_BIN" devices --usb --no-wait | head -1 | awk -F': ' '{print $2}')"
  [ -n "$UDID" ] || { echo "没有检测到 USB 连接的 iPhone（需解锁并信任本机）" >&2; exit 1; }
fi
echo "→ 设备 $UDID"



TAG="${TAG:-$(git -C "$ROOT" ls-remote --tags --refs origin 'ios-v*' | awk '{print $2}' \
  | sed 's#refs/tags/##' | python3 -c '
import sys
tags = sys.stdin.read().split()
def key(t):
    return [int(x) for x in t.split("ios-v")[1].split(".")]
print(max(tags, key=key) if tags else "")
')}"
[ -n "$TAG" ] || { echo "拿不到 ios-v* 标签" >&2; exit 1; }
echo "→ 版本 $TAG"
url="${DOWNLOAD}/${TAG}/${ASSET}"


echo "→ 等待 $ASSET 就绪"
tries=0
until curl -sSfIL -o /dev/null "$url" 2>/dev/null; do
  tries=$((tries + 1))
  [ "$tries" -lt 60 ] || { echo "等待超时：$url 仍不可用（去 Actions 看构建是否失败）" >&2; exit 1; }
  sleep 20
done

mkdir -p "$OUT_DIR"
echo "→ 下载 $ASSET"


rm -f "$OUT_DIR/$ASSET"
curl -sSLf -H "Accept: application/octet-stream" -o "$OUT_DIR/$ASSET" "$url" \
  || { echo "下载失败：release 资产可能尚未就绪，稍后重试" >&2; exit 1; }
ls -lh "$OUT_DIR/$ASSET" | awk '{print "  " $5, $9}'
VERSION=$(unzip -p "$OUT_DIR/$ASSET" Payload/ValenFrench.app/Info.plist 2>/dev/null \
  | python3 -c 'import sys,plistlib; d=plistlib.loads(sys.stdin.buffer.read()); print(d.get("CFBundleShortVersionString","?"), "build", d.get("CFBundleVersion","?"))' 2>/dev/null) \
  || { echo "ipa 不完整或 Info.plist 无法解析" >&2; exit 1; }
echo "  → 实际版本 $VERSION"



KEY_FILE="$(cd "$(dirname "$0")" && pwd)/.coach-key"
INSTALL_IPA="$OUT_DIR/$ASSET"
if [ -s "$KEY_FILE" ]; then
  KEY="$(tr -d '\r\n ' < "$KEY_FILE")"
  echo "→ 注入本机 Hy4 Key（来自 $(basename "$KEY_FILE")）"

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
