# LINT.md — 代码规范

本仓库把 pstack 的「no comments」原则固化成可执行检查：**源码不写解释性文字，约束进入命名、类型、测试、文档或 CI**。检查脚本是 `tools/lint.py`，只依赖 Python 标准库。

## 适用范围

纳入检查：应用源码、测试、工具脚本、小程序页面、根目录 Markdown / JSON / YAML。

排除：

- `plugins/`：vendored 第三方插件，原样保留。
- `docs/`：历史原型与设计文档，含大量 HTML 结构说明，不作为应用源码。
- `ios/ValenFrench.xcodeproj/`：Xcode 生成物，格式自带注释标记。
- `ios/ValenFrench/Resources/Data.json`：由 `tools/export-data.cjs` 生成。
- `node_modules/`、`__pycache__/`、`.workbuddy/`、`.git/`。

## 规则

1. **源码零注释**
   - Swift：禁止 `//`、`///`、`/* */`。
   - JS / CJS / WXSS：禁止 `//`、`/* */`。
   - WXML / Markdown：禁止 ``。
   - Python / Shell / YAML：禁止 `#` 行注释；Shebang 是唯一例外。
   - Swift 的 `#if os(iOS)` 是编译条件，不是注释，允许保留。
   - 字符串、正则、模板字面量中的内容不算注释。
2. **口头约束必须编码**
   - 注释被禁止后，延期标记、风险口号和「别改」类提示没有藏身之处。
   - 真实约束要写成类型、测试、CI 检查或本文档条目；无法编码的约束写进 README / 架构文档，不留在代码行间。
   - 词库内容、用户文案或数据字段里出现的同形单词不受此规则约束。
3. **空白规范**
   - 统一 LF 换行。
   - 行末不留空格或制表符。
   - 源码不缩进用制表符。
   - 文件末尾恰好一个换行。
4. **语法可解析**
   - JS / CJS 必须通过 `node --check`。
   - Python 必须通过内置编译。
   - Swift 可选加 `--swift` 调用 `xcrun swiftc -parse-as-library -typecheck` 对 App 源码做全量类型检查；Tests 由 `test-core.sh` 单独编译。

## 使用

```bash
python3 tools/lint.py          # 静态规则 + JS / Python 语法
python3 tools/lint.py --fix    # 删除注释、修正空白，再重新检查
python3 tools/lint.py --swift  # 追加 Swift 全量类型检查
```

`--fix` 只处理可机械修复的项：注释、CRLF、行末空白、文件末尾换行。命名不清、魔法值、错误兜底、重复分支等问题必须手工修，随后补测试证明行为不变。

## 完成前检查

```bash
python3 tools/lint.py
node --test tests/*.test.cjs
./tools/test-core.sh
node tools/export-data.cjs --check
```

Swift UI 改动再加：

```bash
python3 tools/lint.py --swift
```

## 例外登记

例外必须同时满足两点：无法改成代码结构；缺失会破坏构建或法律要求。登记位置是本节，不是源码注释。当前无源码例外。
