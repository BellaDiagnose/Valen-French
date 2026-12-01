import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        GeometryReader { proxy in
            let top = proxy.safeAreaInsets.top
            let bottom = proxy.safeAreaInsets.bottom
            let screen = store.screen

            ZStack(alignment: .top) {
                Theme.bg

                VStack(spacing: 0) {
                    HeaderView(topInset: top)

                    ZStack(alignment: .topTrailing) {
                        pageContent(screen, bottom: bottom)
                        if screen.menusOpen {
                            ModuleMenuView()
                                .padding(.top, 6)
                                .padding(.trailing, 16)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if screen.page == .study {
                        TabBarView(bottomInset: bottom)
                    }
                }
            }
            .ignoresSafeArea(.container, edges: [.top, .bottom])
            .animation(.easeOut(duration: 0.16), value: screen.menusOpen)
        }
        .background(Theme.bg)
        .preferredColorScheme(.light)
        // 内容区随系统字号从 xSmall 到 AX3 缩放；AX4/AX5（2.76x 以上）停在 AX3，
        // 否则固定高度的卡片、横向状态行会溢出无法阅读。tab bar 与顶栏图标按系统惯例不缩放。
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }

    @ViewBuilder
    private func pageContent(_ screen: Screen, bottom: CGFloat) -> some View {
        switch screen.page {
        case .home:
            HomeView(bottomInset: bottom)
        case .study:
            if screen.cardPane {
                CardPaneView()
            } else {
                StudyScrollView()
            }
        case .settings:
            SettingsView(bottomInset: bottom)
        case .analytics:
            AnalyticsView(bottomInset: bottom)
        }
    }
}

// MARK: - 顶栏

private struct HeaderView: View {
    @EnvironmentObject private var store: LearningStore
    let topInset: CGFloat

    var body: some View {
        let screen = store.screen
        ZStack {
            HStack {
                Button {
                    if screen.page == .home { store.openSettings() } else { store.goHome() }
                } label: {
                    Image(systemName: screen.page == .home ? "gearshape" : "house")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(Theme.primary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.leading, -9)
                .accessibilityLabel(screen.page == .home ? "设置" : "返回首页")

                Spacer(minLength: 8)

                if screen.page == .study {
                    Button { store.toggleMenu() } label: {
                        ZStack {
                            Circle()
                                .stroke(Color(hex: "#e4f1e9"), lineWidth: 3)
                            Circle()
                                .trim(from: 0, to: max(0.02, min(1, Double(screen.ring.percent) / 100)))
                                .stroke(Theme.primary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 0) {
                                Text("\(screen.ring.label)")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Theme.ink)
                                Text(screen.ring.unit)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Theme.sub)
                            }
                        }
                        .frame(width: 44, height: 44)
                        .background(Theme.paper)
                        .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
            }

            VStack(spacing: 1) {
                Text(screen.navTitle)
                    .adaptiveFont(17, weight: .bold)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if !screen.navSub.isEmpty {
                    Text(screen.navSub)
                        .adaptiveFont(11, weight: .medium)
                        .foregroundStyle(Theme.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, topInset + 6)
        .padding(.bottom, 7)
        .background(Theme.paper.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(hex: "#edf3ef")).frame(height: 0.5)
        }
    }
}

// MARK: - 科目切换菜单

private struct ModuleMenuView: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        let screen = store.screen
        VStack(spacing: 2) {
            ForEach(screen.modules) { module in
                Button { store.openModule(module.id) } label: {
                    HStack(spacing: 12) {
                        Text(module.code)
                            .adaptiveFont(12, weight: .heavy)
                            .foregroundStyle(Color(hex: module.colorHex))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.tint(module.colorHex, 0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        Text(module.name)
                            .adaptiveFont(13.5)
                            .foregroundStyle(module.id == screen.moduleId ? Theme.primary : Theme.ink)
                        Spacer(minLength: 0)
                        Text(module.id == screen.moduleId ? "✓" : "↗")
                            .adaptiveFont(12)
                            .foregroundStyle(Theme.sub)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background(module.id == screen.moduleId ? Theme.soft : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .frame(width: 225)
        .background(Theme.paper)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 0.5)
        )
        .shadow(color: Theme.deep.opacity(0.19), radius: 22, x: 0, y: 12)
    }
}

// MARK: - 底部 tab

/// 系统标准 tab bar：49pt 内容区 + 底部安全区、顶部 hairline 分隔线、
/// 半透明毛玻璃底（内容可从下方滚过）、SF Symbols 图标 + 10pt 标签、选中态用主题主色。
private struct TabBarView: View {
    @EnvironmentObject private var store: LearningStore
    let bottomInset: CGFloat

    private static let tabs: [StudyTab] = [.card, .points, .quiz, .reference, .plan]

    var body: some View {
        let screen = store.screen
        // 讲解页是从自测里推进去的子页面，tab bar 上继续高亮「自测」，保证始终有一个选中项。
        let active: StudyTab = screen.tab == .explain ? .quiz : screen.tab
        VStack(spacing: 0) {
            Rectangle()
                .fill(Theme.hairline)
                .frame(height: 0.5)

            HStack(spacing: 0) {
                ForEach(Self.tabs, id: \.rawValue) { tab in
                    item(tab, selected: tab == active, kind: screen.moduleKind)
                }
            }
            .frame(height: 49)
            .padding(.bottom, bottomInset)
        }
        .background(.bar)
    }

    private func item(_ tab: StudyTab, selected: Bool, kind: ModuleKind) -> some View {
        let tint = selected ? Theme.primary : Theme.sub
        return Button {
            store.selectTab(tab)
        } label: {
            VStack(spacing: 3) {
                Image(systemName: symbol(tab, selected: selected))
                    .font(.system(size: 21, weight: .regular))
                    .frame(height: 25)
                Text(label(tab, kind: kind))
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label(tab, kind: kind))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private func symbol(_ tab: StudyTab, selected: Bool) -> String {
        switch tab {
        case .card:      return selected ? "rectangle.stack.fill" : "rectangle.stack"
        case .points:    return selected ? "lightbulb.fill" : "lightbulb"
        case .quiz:      return selected ? "checkmark.circle.fill" : "checkmark.circle"
        case .reference: return selected ? "tablecells.fill" : "tablecells"
        case .plan:      return "calendar"
        case .explain:   return selected ? "text.bubble.fill" : "text.bubble"
        }
    }

    private func label(_ tab: StudyTab, kind: ModuleKind) -> String {
        if tab == .reference { return kind == .french ? "变位表" : "公式" }
        return tab.label
    }
}

// MARK: - 滚动容器

struct StudyScrollView: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                switch store.screen.tab {
                case .points: PointsView()
                case .quiz: QuizView()
                case .reference: ReferenceView()
                case .plan: PlanView()
                case .explain: ExplainView()
                case .card: EmptyView()
                }
                if !store.screen.notice.isEmpty {
                    Text(store.screen.notice)
                        .adaptiveFont(12)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Theme.deep)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .padding(.bottom, 12)
                }
                Color.clear.frame(height: 16)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
        }
        .scrollIndicators(.hidden)
    }
}
