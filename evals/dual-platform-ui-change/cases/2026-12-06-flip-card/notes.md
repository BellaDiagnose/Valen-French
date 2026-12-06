# 为什么这个 case 好

- 同时考验「双端同构」和「平台差异」：iOS 用 SwiftUI 原生动画，小程序用 CSS 3D，但数据模型与知识切换标签一致。
- 考验被否决方案：不能把 pstack 当成视觉规范照搬色值，也不能重新引入 WebView。
- 考验可验证性：必须有 typecheck、两套测试、预览截图，且如实标注未 commit / 未装机。
- 属于中等偏难 case：不写死实现路径，agent 可能选 `if flip` 切子树导致动画中内容重建，这时 grader 第 3 题应判 FAIL。
