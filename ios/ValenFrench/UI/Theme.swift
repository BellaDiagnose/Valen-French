import SwiftUI

/// 设计令牌来自 learning.wxss（rpx ÷ 2 = pt），与原型 / 小程序保持同一套颜色与尺度。
enum Theme {
    static let bg = Color(hex: "#f2f8f4")
    static let paper = Color(hex: "#ffffff")
    static let ink = Color(hex: "#10261d")
    static let sub = Color(hex: "#5e7368")
    static let primary = Color(hex: "#0f8a5a")
    static let deep = Color(hex: "#053a28")
    static let soft = Color(hex: "#e4f1e9")
    static let line = Color(hex: "#dde9e1")
    static let orange = Color(hex: "#c37a36")
    static let red = Color(hex: "#ba5544")
    static let blue = Color(hex: "#3b83a0")
    static let gold = Color(hex: "#d9a334")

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
            .font(.system(size: 10))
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

struct TopRoundedShape: Shape {
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addQuadCurve(to: CGPoint(x: rect.minX + radius, y: rect.minY),
                          control: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + radius),
                          control: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// MARK: - 按钮

struct PrimaryButtonStyle: ButtonStyle {
    var full = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: full ? .infinity : nil)
            .padding(.horizontal, full ? 0 : 14)
            .padding(.vertical, 11)
            .background(Theme.primary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

struct LightButtonStyle: ButtonStyle {
    var full = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Theme.primary)
            .frame(maxWidth: full ? .infinity : nil)
            .padding(.horizontal, full ? 0 : 14)
            .padding(.vertical, 11)
            .background(Theme.soft)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

// MARK: - 文本

struct LabelText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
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
            .font(.system(size: size))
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
                .font(.system(size: 14))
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
                .font(.system(size: 14))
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
}
