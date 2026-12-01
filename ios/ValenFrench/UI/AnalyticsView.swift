import SwiftUI

struct AnalyticsView: View {
    @EnvironmentObject private var store: LearningStore
    let bottomInset: CGFloat

    var body: some View {
        let screen = store.screen
        ScrollView {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    kpi("\(screen.analytics.due)", "张到期")
                    kpi("\(screen.analytics.pending)", "待核对")
                    kpi("\(screen.analytics.recent.count)", "近期记录")
                }
                .padding(.bottom, 14)

                Surface {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("实测记忆曲线")
                            .adaptiveFont(16, weight: .bold)
                            .foregroundStyle(Theme.ink)
                        CurveChart(bins: screen.analytics.curve)
                            .frame(height: 150)
                            .padding(.top, 10)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("实测记忆曲线")
                            .accessibilityValue(curveSummary(screen.analytics.curve))
                        Text("按复习间隔统计无提示默写；缺少样本不连线，不补造数据。")
                            .adaptiveFont(11)
                            .foregroundStyle(Theme.sub)
                            .padding(.top, 8)
                    }
                }
                .padding(.bottom, 14)

                Surface {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("记忆阶段")
                            .adaptiveFont(16, weight: .bold)
                            .foregroundStyle(Theme.ink)
                            .padding(.bottom, 4)
                        ForEach(screen.analytics.stages) { stage in
                            HStack(spacing: 9) {
                                Text(stage.label)
                                    .adaptiveFont(11)
                                    .foregroundStyle(Theme.sub)
                                    .lineLimit(1)
                                    .frame(minWidth: 34, alignment: .leading)
                                GeometryReader { proxy in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 4).fill(Theme.soft)
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Theme.primary)
                                            .frame(width: proxy.size.width * stage.width / 100)
                                    }
                                }
                                .frame(height: 8)
                                Text("\(stage.count)")
                                    .adaptiveFont(11, weight: .bold)
                                    .foregroundStyle(Theme.ink)
                                    .lineLimit(1)
                                    .frame(minWidth: 32, alignment: .trailing)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                }
                .padding(.bottom, 14)

                Surface {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("最近学习记录")
                            .adaptiveFont(16, weight: .bold)
                            .foregroundStyle(Theme.ink)
                            .padding(.bottom, 4)
                        ForEach(screen.analytics.recent) { row in
                            VStack(alignment: .leading, spacing: 1) {
                                Text(row.label)
                                    .adaptiveFont(13, weight: .semibold)
                                    .foregroundStyle(Theme.ink)
                                Text("\(row.result) · \(row.method)")
                                    .adaptiveFont(11)
                                    .foregroundStyle(Theme.sub)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 9)
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(Theme.line).frame(height: 0.5)
                            }
                        }
                        if screen.analytics.recent.isEmpty {
                            SubText("暂时没有作答记录。").padding(.top, 6)
                        }
                    }
                }
                .padding(.bottom, 14)

                Surface {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Hy 学习评估")
                            .adaptiveFont(16, weight: .bold)
                            .foregroundStyle(Theme.ink)
                        SubText("按设置中的代理地址发送学习摘要；未连接时本地学习不受影响。")
                            .padding(.top, 3)

                        Button(store.busyEvaluating ? "评估中…" : "Hy 评估提醒") {
                            Task { await store.evaluateWithCoach() }
                        }
                        .buttonStyle(PrimaryButtonStyle(full: true))
                        .padding(.top, 10)
                        .disabled(store.busyEvaluating)

                        if let evaluation = store.evaluation {
                            Text(evaluation)
                                .adaptiveFont(13)
                                .foregroundStyle(Theme.ink)
                                .lineSpacing(4)
                                .padding(.top, 10)
                        }
                        if let error = store.evaluationError {
                            Text(error)
                                .adaptiveFont(12)
                                .foregroundStyle(Theme.red)
                                .padding(.top, 8)
                        }
                    }
                }
                .padding(.bottom, 14)

                Color.clear.frame(height: 16 + bottomInset)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
        }
        .scrollIndicators(.hidden)
    }

    /// Canvas 画出来的东西 VoiceOver 完全读不到，另外给一段文字摘要。
    private func curveSummary(_ bins: [Analytics.CurveBin]) -> String {
        let parts = bins.compactMap { bin in
            bin.percentage.map { "\(bin.label) \($0)%" }
        }
        return parts.isEmpty ? "暂无样本" : parts.joined(separator: "，")
    }

    private func kpi(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .adaptiveFont(23, weight: .heavy)
                .foregroundStyle(Theme.primary)
            Text(label)
                .adaptiveFont(11)
                .foregroundStyle(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.paper)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Theme.deep.opacity(0.06), radius: 12, x: 0, y: 5)
    }
}

/// 记忆保持率曲线：只连有样本的点，空档断开。
struct CurveChart: View {
    let bins: [Analytics.CurveBin]
    @Environment(\.dynamicTypeSize) private var typeSize

    /// 6 个分档要平分一屏宽度，无障碍字号下按 11pt 缩放会把标签挤成省略号，
    /// 这一处单独降到 8pt 基准（放大后仍大于常规字号的 11pt）。
    private var labelSize: CGFloat { typeSize.isAccessibilitySize ? 8 : 11 }

    var body: some View {
        VStack(spacing: 6) {
            Canvas { context, size in
                // 参考线
                for level in [0.0, 0.5, 1.0] {
                    var line = Path()
                    let y = size.height * level
                    line.move(to: CGPoint(x: 0, y: y))
                    line.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(line, with: .color(Theme.line), style: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                }

                let step = bins.isEmpty ? size.width : size.width / CGFloat(bins.count - 1)
                var path = Path()
                var started = false
                for (index, bin) in bins.enumerated() {
                    guard let percent = bin.percentage else { started = false; continue }
                    let point = CGPoint(x: CGFloat(index) * step,
                                        y: size.height * (1 - CGFloat(percent) / 100))
                    if started { path.addLine(to: point) } else { path.move(to: point); started = true }
                }
                context.stroke(path, with: .color(Theme.primary),
                               style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                for (index, bin) in bins.enumerated() {
                    guard let percent = bin.percentage else { continue }
                    let rect = CGRect(x: CGFloat(index) * step - 3,
                                      y: size.height * (1 - CGFloat(percent) / 100) - 3,
                                      width: 6, height: 6)
                    context.fill(Path(ellipseIn: rect), with: .color(Theme.primary))
                }
            }

            HStack {
                ForEach(bins) { bin in
                    VStack(spacing: 1) {
                        Text(bin.percentage.map { "\($0)" } ?? "—")
                            .adaptiveFont(11, weight: .bold)
                            .foregroundStyle(Theme.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(bin.label)
                            .adaptiveFont(labelSize)
                            .foregroundStyle(Theme.sub)
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}
