#!/bin/sh
# Swift 内核的本地校验：先确认 Data.json 与 core 源一致，再编译并跑等价测试。
# 只用 CommandLineTools（本机没有 Xcode），编译产物落在临时目录。
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

node tools/export-data.cjs --check

CLT=$(xcode-select -p)
WORK="${TMPDIR:-/tmp}/valen-swift-root"

# CommandLineTools 的 usr/include/swift 下 module.modulemap 与 bridging.modulemap
# 重复定义 SwiftBridging，Foundation 因此无法编译。用一棵去掉重复项的符号链接树绕过，
# 不改系统目录。
if [ ! -d "$WORK/usr/include/swift" ]; then
  rm -rf "$WORK"
  mkdir -p "$WORK/usr/lib" "$WORK/usr/include/swift"
  ln -s "$CLT/usr/lib/swift" "$WORK/usr/lib/swift"
  for entry in "$CLT"/usr/include/*; do
    ln -s "$entry" "$WORK/usr/include/$(basename "$entry")"
  done
  for entry in "$CLT"/usr/include/swift/*; do
    name=$(basename "$entry")
    [ "$name" = "bridging.modulemap" ] || ln -s "$entry" "$WORK/usr/include/swift/$name"
  done
fi

OUT="${TMPDIR:-/tmp}/valen-corecheck"
mkdir -p "$OUT"

# 纯内核（不依赖 Keychain / 网络）：状态机单独编译，避免把 UI 服务拖进来。
ENGINE=$(ls ios/ValenFrench/Core/*.swift | grep -v 'LearningStore.swift')

echo "→ 编译 iOS 内核与测试"
swiftc -resource-dir "$WORK/usr/lib/swift" -Onone \
  -o "$OUT/corecheck" \
  $ENGINE \
  ios/Tests/CoreCheck/main.swift

echo "→ 运行内核测试"
"$OUT/corecheck"

echo "→ 编译状态机冒烟测试"
swiftc -resource-dir "$WORK/usr/lib/swift" -Onone \
  -o "$OUT/storecheck" \
  $ENGINE \
  ios/ValenFrench/Core/LearningStore.swift \
  ios/ValenFrench/Services/CoachService.swift \
  ios/Tests/StoreCheck/StoreMain.swift

echo "→ 运行状态机冒烟测试"
"$OUT/storecheck"
