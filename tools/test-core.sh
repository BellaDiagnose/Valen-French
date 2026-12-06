#!/bin/sh


set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

node tools/export-data.cjs --check

CLT=$(xcode-select -p)
WORK="${TMPDIR:-/tmp}/valen-swift-root"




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
