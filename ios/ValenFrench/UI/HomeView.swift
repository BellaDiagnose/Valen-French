import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: LearningStore
    @Environment(\.dynamicTypeSize) private var typeSize
    let bottomInset: CGFloat

    var body: some View {
        let screen = store.screen
        ScrollView {
            VStack(spacing: 0) {
                hero(screen)
                tasks(screen)
                status(screen)
                Text("内容库 · 自由学习")
                    .adaptiveFont(16, weight: .bold)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 18)
                    .padding(.bottom, 10)
                modules(screen)
                if !screen.notice.isEmpty {
                    Text(screen.notice)
                        .adaptiveFont(12)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Theme.deep)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .padding(.top, 12)
                }
                Color.clear.frame(height: 16 + bottomInset)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: hero

    private func hero(_ screen: Screen) -> some View {
        // 无障碍字号下横排会把主标题挤成三行，改为纵向堆叠
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 14) {
                    heroText(screen)
                    budgetBadge(screen)
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    heroText(screen)
                    Spacer(minLength: 0)
                    budgetBadge(screen)
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 26)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .background(
            // 文字只覆盖渐变进度 t≤0.35 的一段（startPoint→endPoint 投影），预算块在 t≈0.57。
            // 终点取 #14724a：白字 5.94、副文 #dbefe3 4.94，都过 4.5；原 #37b17e 只有 2.71 / 2.25。
            LinearGradient(colors: [Color(hex: "#053a28"), Color(hex: "#0a5f3e"), Color(hex: "#14724a")],
                           startPoint: UnitPoint(x: 0.06, y: 0.1), endPoint: UnitPoint(x: 1, y: 0.95))
        )
        .clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
        .padding(.bottom, 14)
    }

    private func heroText(_ screen: Screen) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(screen.studentUpper) · TODAY")
                .adaptiveFont(11, weight: .bold)
                .kerning(3)
                .foregroundStyle(Color(hex: "#c2e4d1"))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("今天按计划学")
                .adaptiveFont(25, weight: .bold)
                .foregroundStyle(.white)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Text("已完成 \(screen.today.done) / \(screen.today.total) 项 · 连续 \(screen.streak) 天")
                .adaptiveFont(12)
                .foregroundStyle(Color(hex: "#dbefe3"))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)
        }
    }

    /// 每日预算入口。常规字号是 76×80 方形数字块，无障碍字号下改成横向胶囊，
    /// 否则 28pt 的数字会撑破固定框。
    private func budgetBadge(_ screen: Screen) -> some View {
        Menu {
            ForEach([10, 15, 20, 30, 40, 60], id: \.self) { minutes in
                Button("\(minutes) 分钟") { store.setMinutes(minutes) }
            }
        } label: {
            Group {
                if typeSize.isAccessibilitySize {
                    HStack(spacing: 6) {
                        Text("\(screen.minutes)")
                            .adaptiveFont(22, weight: .heavy)
                        Text("分钟")
                            .adaptiveFont(12)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .fixedSize(horizontal: true, vertical: false)
                } else {
                    VStack(spacing: 1) {
                        Text("\(screen.minutes)")
                            .adaptiveFont(28, weight: .heavy)
                        HStack(spacing: 3) {
                            Text("分钟预算")
                                .adaptiveFont(11)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8, weight: .semibold))
                        }
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: 76, height: 80)
                }
            }
            .foregroundStyle(.white)
            .background(Color.white.opacity(0.13))
            .clipShape(RoundedRectangle(cornerRadius: typeSize.isAccessibilitySize ? 16 : 23, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: typeSize.isAccessibilitySize ? 16 : 23, style: .continuous)
                    .stroke(Color.white.opacity(0.21), lineWidth: 0.5)
            )
        }
        .accessibilityLabel("每日时间预算，当前 \(screen.minutes) 分钟")
    }

    // MARK: 今日任务

    @ViewBuilder
    private func tasks(_ screen: Screen) -> some View {
        VStack(spacing: 10) {
            ForEach(screen.tasks) { task in
                Button { store.openTask(task.id) } label: {
                    HStack(spacing: 12) {
                        Text(task.completed ? "✓" : "\(task.index + 1)")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.primary)
                            .frame(width: 33, height: 33)
                            .background(Theme.soft)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .adaptiveFont(15, weight: .bold)
                                .foregroundStyle(Theme.ink)
                            Text("\(task.moduleName) · \(task.minutes) 分 · \(task.done)/\(task.target) "
                                 + (task.activity == .expression ? "份解释" : "条作答"))
                                .adaptiveFont(11)
                                .foregroundStyle(Theme.sub)
                            Text(task.reason)
                                .adaptiveFont(11)
                                .foregroundStyle(Theme.muted)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        if task.completed {
                            Text("完成")
                                .adaptiveFont(13)
                                .foregroundStyle(Theme.primary)
                                .lineLimit(1)
                        } else {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.primary)
                        }
                    }
                    .padding(16)
                    .background(Theme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                    .shadow(color: Theme.deep.opacity(0.06), radius: 16, x: 0, y: 6)
                }
                .buttonStyle(.plain)
            }

            if screen.tasks.isEmpty {
                Surface {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("今天的预算已用完")
                            .adaptiveFont(16, weight: .bold)
                            .foregroundStyle(Theme.ink)
                        SubText("可以查看学习记录，或从内容库自由复习。")
                    }
                }
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: 学习状态

    private func status(_ screen: Screen) -> some View {
        Surface {
            HStack(spacing: 16) {
                ZStack {
                    ProgressRing(percent: screen.rings.today, color: Theme.primary, lineWidth: 10, diameter: 104)
                    ProgressRing(percent: screen.rings.memory, color: Theme.gold, lineWidth: 10, diameter: 78)
                    ProgressRing(percent: screen.rings.solid, color: Theme.blue, lineWidth: 10, diameter: 52)
                    VStack(spacing: 0) {
                        Text("\(screen.rings.today)%")
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(Theme.ink)
                        Text("今日")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.sub)
                    }
                }
                .frame(width: 108, height: 108)

                VStack(alignment: .leading, spacing: 0) {
                    Text("学习状态")
                        .adaptiveFont(14, weight: .semibold)
                        .foregroundStyle(Theme.sub)
                    Text("待复习 \(screen.totals.due) 项 · 累计 \(screen.totals.studied) 条")
                        .adaptiveFont(11)
                        .foregroundStyle(Theme.sub)
                        .padding(.top, 2)
                    statusLine(color: Theme.primary, name: "今日背诵",
                               value: "\(screen.today.done)/\(screen.today.total)",
                               percent: screen.rings.today)
                    statusLine(color: Theme.gold, name: "记忆状态",
                               value: "\(screen.totals.studied)/\(screen.totals.total)",
                               percent: screen.rings.memory)
                    statusLine(color: Theme.blue, name: "长期固化",
                               value: "\(screen.totals.graduated)/\(screen.totals.total)",
                               percent: screen.rings.solid)
                }
            }
        }
        .padding(.bottom, 14)
    }

    private func statusLine(color: Color, name: String, value: String, percent: Int) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(name).adaptiveFont(12).foregroundStyle(Theme.sub).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Text(value).adaptiveFont(12, weight: .semibold).foregroundStyle(Theme.ink).lineLimit(1)
            Text("\(percent)%").adaptiveFont(11).foregroundStyle(Theme.sub).lineLimit(1)
        }
        .padding(.top, 6)
    }

    // MARK: 模块卡

    private func modules(_ screen: Screen) -> some View {
        // 两列在超大字号下会把模块名和百分比挤成多行，无障碍字号改单列
        let columns = typeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(screen.modules) { module in
                Button { store.openModule(module.id) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(module.code)
                                .adaptiveFont(12, weight: .heavy)
                                .foregroundStyle(Color(hex: module.colorHex))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Theme.tint(module.colorHex, 0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.sub)
                        }
                        Text(module.name)
                            .adaptiveFont(18, weight: .bold)
                            .foregroundStyle(Theme.ink)
                            .padding(.top, 11)
                        Text(module.desc)
                            .adaptiveFont(11)
                            .foregroundStyle(Theme.sub)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Spacer(minLength: 8)

                        HStack(alignment: .firstTextBaseline) {
                            Text("\(module.percent)%")
                                .adaptiveFont(25, weight: .heavy)
                                .foregroundStyle(Color(hex: module.colorHex))
                            Spacer(minLength: 4)
                            Text("已学 \(module.studied)/\(module.total)")
                                .adaptiveFont(11)
                                .foregroundStyle(Theme.sub)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        ProgressBar(value: Double(module.percent) / 100, color: Color(hex: module.colorHex), height: 5)
                            .padding(.top, 6)
                        HStack {
                            Text("固化 \(module.graduated)")
                            Spacer(minLength: 0)
                            Text("待复习 \(module.due)")
                        }
                        .adaptiveFont(11)
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 6)
                    }
                    .padding(17)
                    .frame(minHeight: 192, alignment: .topLeading)
                    .background(Theme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(Color(hex: module.colorHex))
                            .frame(height: 4)
                            .clipShape(RoundedRectangle(cornerRadius: 2))
                    }
                    .shadow(color: Theme.deep.opacity(0.06), radius: 16, x: 0, y: 6)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
