import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: LearningStore
    let bottomInset: CGFloat

    var body: some View {
        let screen = store.screen
        ScrollView {
            VStack(spacing: 0) {
                hero(screen)
                tasks(screen)
                status(screen)
                Text("内容库 · 自由学习")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 18)
                    .padding(.bottom, 10)
                modules(screen)
                if !screen.notice.isEmpty {
                    Text(screen.notice)
                        .font(.system(size: 12))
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
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("\(screen.studentUpper) · TODAY")
                    .font(.system(size: 11, weight: .bold))
                    .kerning(3)
                    .foregroundStyle(Color(hex: "#c2e4d1"))
                Text("今天按计划学")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.top, 8)
                Text("已完成 \(screen.today.done) / \(screen.today.total) 项 · 连续 \(screen.streak) 天")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: "#dbefe3"))
                    .padding(.top, 5)
            }
            Spacer(minLength: 0)

            Menu {
                ForEach([10, 15, 20, 30, 40, 60], id: \.self) { minutes in
                    Button("\(minutes) 分钟") { store.setMinutes(minutes) }
                }
            } label: {
                VStack(spacing: 1) {
                    Text("\(screen.minutes)")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(.white)
                    Text("分钟预算⌄")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .frame(width: 76, height: 80)
                .background(Color.white.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .stroke(Color.white.opacity(0.21), lineWidth: 0.5)
                )
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 26)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
        .background(
            LinearGradient(colors: [Color(hex: "#053a28"), Color(hex: "#109362"), Color(hex: "#37b17e")],
                           startPoint: UnitPoint(x: 0.06, y: 0.1), endPoint: UnitPoint(x: 1, y: 0.95))
        )
        .clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
        .padding(.bottom, 14)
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
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.ink)
                            Text("\(task.moduleName) · \(task.minutes) 分 · \(task.done)/\(task.target) "
                                 + (task.activity == .expression ? "份解释" : "条作答"))
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.sub)
                            Text(task.reason)
                                .font(.system(size: 10))
                                .foregroundStyle(Color(hex: "#7c9486"))
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Text(task.completed ? "完成" : "→")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.primary)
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
                            .font(.system(size: 16, weight: .bold))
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
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.sub)
                    }
                }
                .frame(width: 108, height: 108)

                VStack(alignment: .leading, spacing: 0) {
                    Text("学习状态")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.sub)
                    Text("待复习 \(screen.totals.due) 项 · 累计 \(screen.totals.studied) 条")
                        .font(.system(size: 11))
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
            Text(name).font(.system(size: 12)).foregroundStyle(Theme.sub)
            Spacer(minLength: 0)
            Text(value).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.ink)
            Text("\(percent)%").font(.system(size: 11)).foregroundStyle(Theme.sub)
        }
        .padding(.top, 6)
    }

    // MARK: 模块卡

    private func modules(_ screen: Screen) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            ForEach(screen.modules) { module in
                Button { store.openModule(module.id) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(module.code)
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundStyle(Color(hex: module.colorHex))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Theme.tint(module.colorHex, 0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            Spacer(minLength: 0)
                            Text("↗").font(.system(size: 13)).foregroundStyle(Theme.sub)
                        }
                        Text(module.name)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.top, 11)
                        Text(module.desc)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.sub)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Spacer(minLength: 8)

                        HStack(alignment: .firstTextBaseline) {
                            Text("\(module.percent)%")
                                .font(.system(size: 25, weight: .heavy))
                                .foregroundStyle(Color(hex: module.colorHex))
                            Spacer(minLength: 4)
                            Text("已学 \(module.studied)/\(module.total)")
                                .font(.system(size: 10))
                                .foregroundStyle(Theme.sub)
                        }
                        ProgressBar(value: Double(module.percent) / 100, color: Color(hex: module.colorHex), height: 5)
                            .padding(.top, 6)
                        HStack {
                            Text("固化 \(module.graduated)")
                            Spacer(minLength: 0)
                            Text("待复习 \(module.due)")
                        }
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: "#849b8e"))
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
