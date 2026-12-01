import SwiftUI
#if os(iOS)
import UIKit
#endif

/// 设计令牌来自 learning.wxss（rpx ÷ 2 = pt），与原型 / 小程序保持同一套颜色与尺度。
///
/// 色值按 WCAG 2.1 对比度校准过：正文类文字对白底 ≥ 4.5、纯图形 ≥ 3.0。
/// 原值（小程序侧同步更新）在括号里，改动只在亮度维度，色相饱和度不动。
enum Theme {
    static let bg = Color(hex: "#f2f8f4")
    static let paper = Color(hex: "#ffffff")
    static let ink = Color(hex: "#10261d")
    static let sub = Color(hex: "#5e7368")            // 5.09 on white
    /// 主色：on white 5.36、on soft 4.61、白字 on 它 5.36（原 #0f8a5a 只有 4.37/3.76）
    static let primary = Color(hex: "#0d7a50")
    static let deep = Color(hex: "#053a28")
    static let soft = Color(hex: "#e4f1e9")
    static let line = Color(hex: "#dde9e1")
    /// tab bar 顶部分隔线：比卡片描边重一档，才能在毛玻璃底上看清。
    static let hairline = Color(hex: "#c7d6cd")
    /// 卡片页脚、任务理由这类「最小号说明文字」（原 #849b8e 2.97 / #7c9486 3.26）
    static let muted = Color(hex: "#647a6e")          // 4.61 on white
    /// 到期提醒（原 #c37a36 3.41）
    static let orange = Color(hex: "#a4672e")         // 4.61 on white
    static let red = Color(hex: "#ba5544")            // 4.72 on white
    /// 长期固化环 + 生物模块徽章文字（原 #3b83a0 4.25）
    static let blue = Color(hex: "#387d99")           // 4.60 on white
    /// 记忆状态环，纯图形（原 #d9a334 2.27）
    static let gold = Color(hex: "#bf8c24")           // 3.00 on white

    static let surfaceRadius: CGFloat = 22
    static let cardRadius: CGFloat = 24

    static func tint(_ hex: String, _ alpha: Double) -> Color {
        Color(hex: hex).opacity(alpha)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        let value = UInt32(cleaned, radix: 16) ?? 0
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self = Color(red: r, green: g, blue: b)
    }
}

// MARK: - 容器

struct Surface<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(Theme.paper)
            .clipShape(RoundedRectangle(cornerRadius: Theme.surfaceRadius, style: .continuous))
            .shadow(color: Theme.deep.opacity(0.06), radius: 16, x: 0, y: 6)
    }
}

struct Pill: View {
    let text: String

    var body: some View {
        Text(text)
            .adaptiveFont(11)
            .foregroundStyle(Theme.primary)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Theme.soft)
            .clipShape(Capsule())
    }
}

struct ProgressBar: View {
    var value: Double
    var color: Color = Theme.primary
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2).fill(Theme.soft)
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(color)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .frame(height: height)
    }
}

/// 三档进度环：外圈今日、中圈记忆、内圈固化。用圆弧代替 conic-gradient。
struct ProgressRing: View {
    var percent: Int
    var color: Color
    var lineWidth: CGFloat = 8
    var diameter: CGFloat = 100

    var body: some View {
        ZStack {
            Circle().stroke(Color(hex: "#e6f0ea"), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, Double(percent) / 100)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: diameter, height: diameter)
    }
}

// MARK: - 按钮

/// 自定义 ButtonStyle 不会自动处理 `.disabled`，这里读环境里的 isEnabled 自己降透明度；
/// 同时保证 44pt 的最小点击高度（HIG: 44×44 pt）。
struct PrimaryButtonStyle: ButtonStyle {
    var full = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .adaptiveFont(14, weight: .semibold)
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: full ? .infinity : nil)
            .frame(minHeight: 44)
            .padding(.horizontal, full ? 0 : 14)
            .background(Theme.primary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.4)
    }
}

struct LightButtonStyle: ButtonStyle {
    var full = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .adaptiveFont(14, weight: .semibold)
            .foregroundStyle(Theme.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: full ? .infinity : nil)
            .frame(minHeight: 44)
            .padding(.horizontal, full ? 0 : 14)
            .background(Theme.soft)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.4)
    }
}

// MARK: - 文本

struct LabelText: View {
    let text: String

    var body: some View {
        Text(text)
            .adaptiveFont(11, weight: .semibold)
            .foregroundStyle(Theme.primary)
            .kerning(0.5)
    }
}

struct SubText: View {
    let text: String
    var size: CGFloat = 13

    init(_ text: String, size: CGFloat = 13) {
        self.text = text
        self.size = size
    }

    var body: some View {
        Text(text)
            .adaptiveFont(size)
            .foregroundStyle(Theme.sub)
    }
}

struct ReadableBlock: View {
    let label: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            LabelText(text: label)
            Text(text)
                .adaptiveFont(14)
                .foregroundStyle(Theme.ink)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AnswerBlock: View {
    let label: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            LabelText(text: label)
            Text(text)
                .adaptiveFont(14)
                .foregroundStyle(Theme.ink)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(Color(hex: "#f0f7f2"))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }
}

// MARK: - 动态字体

/// 固定 pt 字号在 iOS 上完全不跟随系统字号，HIG 要求支持 Dynamic Type。
/// 这里把设计基准字号（等于系统 `.large` 档的取值）映射到用户当前档位：
/// iOS 走 `UIFontMetrics`，与系统组件同一条缩放曲线；macOS 走查表比例，便于本机渲染预览。
struct ScaledFontModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize
    let size: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    func body(content: Content) -> some View {
        content.font(.system(size: scaledSize, weight: weight, design: design))
    }

    private var scaledSize: CGFloat {
        #if os(iOS)
        UIFontMetrics(forTextStyle: .body)
            .scaledValue(for: size, compatibleWith: UITraitCollection(preferredContentSizeCategory: typeSize.contentSizeCategory))
        #else
        size * typeSize.approximateScale
        #endif
    }
}

extension DynamicTypeSize {
    #if os(iOS)
    var contentSizeCategory: UIContentSizeCategory {
        switch self {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }
    #endif

    /// 系统 body 字号 14/15/16/17/19/21/23/28/33/40/47/53 相对 17pt 的比例。
    var approximateScale: CGFloat {
        switch self {
        case .xSmall: 14.0 / 17
        case .small: 15.0 / 17
        case .medium: 16.0 / 17
        case .large: 1
        case .xLarge: 19.0 / 17
        case .xxLarge: 21.0 / 17
        case .xxxLarge: 23.0 / 17
        case .accessibility1: 28.0 / 17
        case .accessibility2: 33.0 / 17
        case .accessibility3: 40.0 / 17
        case .accessibility4: 47.0 / 17
        case .accessibility5: 53.0 / 17
        @unknown default: 1
        }
    }
}

extension View {
    /// 替代 `.font(.system(size:))`：同样的设计尺寸，但随系统字号缩放。
    func adaptiveFont(_ size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFontModifier(size: size, weight: weight, design: design))
    }
}

// iOS 专属的输入配置：本地用 macOS 交叉检查类型，必须按平台分支。
extension View {
    func plainTextInput() -> some View {
        #if os(iOS)
        return autocorrectionDisabled().textInputAutocapitalization(.never)
        #else
        return self
        #endif
    }

    func numberPadInput() -> some View {
        #if os(iOS)
        return keyboardType(.numberPad)
        #else
        return self
        #endif
    }

    func urlInput() -> some View {
        #if os(iOS)
        return keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
        #else
        return self
        #endif
    }
}
