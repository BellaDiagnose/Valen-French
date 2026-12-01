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
                    Text(screen.page == .home ? "⚙" : "⌂")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.sub)
                        .frame(width: 42, height: 42)
                        .background(Color(hex: "#e9efea"))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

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
                                    .font(.system(size: 9))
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
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.ink)
                if !screen.navSub.isEmpty {
                    Text(screen.navSub)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.primary)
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
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color(hex: module.colorHex))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Theme.tint(module.colorHex, 0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                        Text(module.name)
                            .font(.system(size: 13.5))
                            .foregroundStyle(module.id == screen.moduleId ? Theme.primary : Theme.ink)
                        Spacer(minLength: 0)
                        Text(module.id == screen.moduleId ? "✓" : "↗")
                            .font(.system(size: 12))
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

private struct TabBarView: View {
    @EnvironmentObject private var store: LearningStore
    let bottomInset: CGFloat

    var body: some View {
        let screen = store.screen
        let tabs: [StudyTab] = [.card, .points, .quiz, .reference, .plan]
        HStack(spacing: 2) {
            ForEach(tabs, id: \.rawValue) { tab in
                Button { store.selectTab(tab) } label: {
                    Text(label(tab, kind: screen.moduleKind))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(tab == screen.tab ? Theme.primary : Theme.sub)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(tab == screen.tab ? Theme.paper : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 5)
        .padding(.top, 5)
        .padding(.bottom, 5 + bottomInset)
        .background(TopRoundedShape(radius: 18).fill(Theme.soft))
        .padding(.horizontal, 12)
        .padding(.top, 5)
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
                        .font(.system(size: 12))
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
