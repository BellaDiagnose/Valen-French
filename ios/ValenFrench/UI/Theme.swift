import SwiftUI
#if os(iOS)
import UIKit
#endif





enum Theme {
    static let bg = Color(hex: "#f2f8f4")
    static let paper = Color(hex: "#ffffff")
    static let ink = Color(hex: "#10261d")
    static let sub = Color(hex: "#5e7368")

    static let primary = Color(hex: "#0d7a50")
    static let deep = Color(hex: "#053a28")
    static let soft = Color(hex: "#e4f1e9")
    static let line = Color(hex: "#dde9e1")

    static let hairline = Color(hex: "#c7d6cd")

    static let muted = Color(hex: "#647a6e")

    static let orange = Color(hex: "#a4672e")
    static let red = Color(hex: "#ba5544")

    static let blue = Color(hex: "#387d99")

    static let gold = Color(hex: "#bf8c24")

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

    func adaptiveFont(_ size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFontModifier(size: size, weight: weight, design: design))
    }
}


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
