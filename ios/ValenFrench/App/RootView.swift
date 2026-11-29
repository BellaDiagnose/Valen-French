import SwiftUI

// MARK: - 顶部导航栏
// 小程序由微信原生 navbar 提供：白底、居中标题、左侧灰色圆形「回首页」按钮。
// iOS 首页 / 法语页 / 科学页共用同一条，三个页面是平行关系而非弹层。
struct PageNavBar: View {
    let title: String
    /// 当前科目名，随页面 / 词库 / 学科实时变化；首页无科目时为空
    var subject: String?
    var showHome: Bool = true
    var onHome: () -> Void = {}
    /// 右侧进度环；nil 时不显示（首页）
    var ring: NavRingSpec?
    var ringOpen: Bool = false
    var onRingTap: () -> Void = {}
    /// 首页左上角设置入口（其余页面左上角是回首页按钮）
    var onSettings: () -> Void = {}

    var body: some View {
        ZStack {
            VStack(spacing: 1) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: 0x10261D))
                    .lineLimit(1)

                if let subject, !subject.isEmpty {
                    Text(subject)
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.3)
                        .foregroundColor(Theme.primary)
                        .lineLimit(1)
                }
            }

            HStack {
                if showHome {
                    Button(action: onHome) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Color(hex: 0x4A5B52))
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color(hex: 0xE9EFEA)))
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: onSettings) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Color(hex: 0x4A5B52))
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color(hex: 0xE9EFEA)))
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
                if let ring {
                    NavRingButton(value: ring.value,
                                  unit: ring.unit,
                                  fraction: ring.fraction,
                                  isOpen: ringOpen,
                                  action: onRingTap)
                }
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 44)
        .background(
            Rectangle().fill(Color.white).ignoresSafeArea(edges: .top)
        )
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color(hex: 0xEDF3EF)).frame(height: 0.5)
        }
    }
}

private enum RootPage {
    case home, french, science
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    @State private var page: RootPage = .home
    @State private var scienceSubject: ScienceStore.Subject = .bio
    /// 顶栏科目下拉是否展开
    @State private var menuOpen = false
    /// 科学页今日已背 / 卡组进度，由 ScienceView 回报给顶栏圆环
    @State private var scienceToday = 0
    @State private var scienceProgress = 0.0

    var body: some View {
        VStack(spacing: 0) {
            PageNavBar(title: "BELLA 助手",
                       subject: navSubject,
                       showHome: page != .home,
                       onHome: goHome,
                       ring: page == .home ? nil : ringSpec,
                       ringOpen: menuOpen,
                       onRingTap: toggleMenu,
                       onSettings: { store.showSettings = true })

            ZStack(alignment: .topTrailing) {
                Theme.bg.ignoresSafeArea()

                switch page {
                case .home:
                    HomeView(onOpenFrench: openFrench, onOpenScience: openScience)
                        .transition(.opacity)
                case .french:
                    frenchStack
                        .transition(.opacity)
                case .science:
                    ScienceView(initialSubject: scienceSubject,
                                onNavigate: handleNav,
                                onSubjectChange: { scienceSubject = $0 },
                                onStatsChange: { today, progress in
                                    scienceToday = today
                                    scienceProgress = progress
                                },
                                onOpenSettings: { store.showSettings = true })
                        .transition(.opacity)
                }

                if menuOpen {
                    Color(hex: 0x10261D).opacity(0.07)
                        .ignoresSafeArea()
                        .onTapGesture { closeMenu() }
                        .transition(.opacity)

                    SubjectMenuPanel(current: ringTarget) { target in
                        closeMenu()
                        handleNav(target)
                    }
                    .padding(.trailing, 12)
                    .padding(.top, 2)
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .topTrailing)))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.18), value: menuOpen)
        }
        .background(Theme.bg.ignoresSafeArea())
        .toast(text: $store.toast)
        .sheet(isPresented: $store.showForceQuiz) {
            ForceQuizView()
                .environmentObject(store)
                .interactiveDismissDisabled(true)
        }
        .sheet(isPresented: $store.showCoach) {
            CoachSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $store.showSettings) {
            SettingsSheet()
                .environmentObject(store)
        }
        .onChange(of: page) { _ in menuOpen = false }
        .onAppear { store.ensureDailyCoach() }
    }

    // MARK: 顶栏圆环

    private var ringTarget: ModuleNavTarget {
        guard page == .french else {
            return scienceSubject == .chem ? .chem : .bio
        }
        return store.source == .enavant ? .enavant : .simple
    }

    private var ringSpec: NavRingSpec {
        page == .french
            ? NavRingSpec(value: store.ringDays, unit: "天", fraction: store.ringProgress)
            : NavRingSpec(value: scienceToday, unit: "今日", fraction: scienceProgress)
    }

    private func toggleMenu() {
        withAnimation(.easeOut(duration: 0.18)) { menuOpen.toggle() }
    }

    private func closeMenu() {
        withAnimation(.easeOut(duration: 0.15)) { menuOpen = false }
    }

    /// 顶栏第二行：显示当前页面的**准确科目名**，不再用「科学」这种泛称
    private var navSubject: String? {
        switch page {
        case .home: return nil
        case .french: return store.source.label
        case .science: return scienceSubject.label
        }
    }

    private func goHome() {
        withAnimation(.easeOut(duration: 0.2)) { page = .home }
    }

    // MARK: 法语页（与科学页平行，没有「科学速记」二级入口）

    private var frenchStack: some View {
        VStack(spacing: 0) {
            TabBarView()
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 10)

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// 顶栏下拉里四个科目是平行入口，等价于小程序的 redirectTo（首页由 navbar 的 home 按钮承担）
    private func handleNav(_ target: ModuleNavTarget) {
        switch target {
        case .enavant, .simple:
            let source: WordSource = target == .enavant ? .enavant : .simple
            if store.source != source { store.switchSource(source) }
            store.selectTab(.card)
            withAnimation(.easeOut(duration: 0.2)) { page = .french }
        case .chem, .bio:
            let subject: ScienceStore.Subject = target == .chem ? .chem : .bio
            scienceSubject = subject
            if page != .science {
                withAnimation(.easeOut(duration: 0.2)) { page = .science }
            }
        }
    }

    private func openFrench(_ source: WordSource, _ tab: AppStore.Tab) {
        store.ensureDailyCoach()
        if store.source != source { store.switchSource(source) }
        store.selectTab(tab)
        if tab == .quiz { store.buildQuiz() }
        withAnimation(.easeOut(duration: 0.2)) { page = .french }
    }

    private func openScience(_ subject: ScienceStore.Subject) {
        store.ensureDailyCoach()
        scienceSubject = subject
        withAnimation(.easeOut(duration: 0.2)) { page = .science }
    }

    @ViewBuilder
    private var content: some View {
        switch store.activeTab {
        case .card:
            CardTabView()
        case .quiz:
            QuizTabView()
        case .verb:
            VerbTabView()
        case .plan:
            PlanTabView()
        case .points:
            PointsTabView()
        }
    }
}

// MARK: - 顶部胶囊 Tab

struct TabBarView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppStore.Tab.allCases) { tab in
                let active = store.activeTab == tab
                Button {
                    store.selectTab(tab)
                } label: {
                    Text(tab.label)
                        .font(.system(size: 14, weight: active ? .bold : .semibold))
                        .foregroundColor(active ? Theme.primary : Theme.sub)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(active ? Theme.surface : Color.clear)
                                .shadow(color: active ? Theme.primary.opacity(0.16) : .clear,
                                        radius: 8, x: 0, y: 3)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.chip)
        )
        .animation(.easeOut(duration: 0.18), value: store.activeTab)
    }
}

// MARK: - 今日方案（复盘 + Hy4 分析）

/// 打开 App 时按最近的背诵情况复盘：断更几天、欠了多少张、最该先背什么，
/// 再由 Hy4 复核一遍给一段人话建议。方案本身由 SmartPlanner 本地算好，AI 挂了也照样能背。
struct CoachSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var baseURL = CoachService.baseURL
    @State private var model = CoachService.model
    @State private var token = CoachService.token
    @State private var editing = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    vitals
                    planCard
                    coachCard
                    if editing { settingsCard } else { settingsEntry }
                    gapTestEntry
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("今日方案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.primary)
                }
            }
            .safeAreaInset(edge: .bottom) { startBar }
            .onAppear { store.loadCoach() }
        }
    }

    // MARK: 体检

    private var vitals: some View {
        HStack(spacing: 8) {
            vitalCell("\(store.gapDays)", "天没打开",
                      store.gapDays >= SmartPlanner.gapStopNewDays ? Theme.warn : Theme.sub)
            vitalCell("\(store.dailyPlan?.backlog ?? 0)", "张到期", Theme.primary)
            vitalCell("\(store.dailyPlan?.overdueDays ?? 0)", "最久逾期天", Theme.warn)
            vitalCell(completionText, "昨天完成", Theme.sub)
        }
    }

    private func vitalCell(_ value: String, _ label: String, _ tint: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(Theme.sub)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.surface))
    }

    private var completionText: String {
        guard let rate = store.plan.yesterdayRate else { return "—" }
        return "\(Int((rate * 100).rounded()))%"
    }

    // MARK: 方案

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(store.coachHeadline ?? store.dailyPlan?.headline ?? "正在排卡…")
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(Array((store.dailyPlan?.groups ?? []).enumerated()), id: \.offset) { _, group in
                HStack(alignment: .top, spacing: 9) {
                    Text("\(group.count)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .frame(width: 30, height: 22)
                        .background(Capsule().fill(group.count == 0 ? Theme.sub.opacity(0.45) : Theme.primary))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(group.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Theme.ink)
                        Text(group.why)
                            .font(.system(size: 11.5))
                            .foregroundColor(Theme.sub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 16)
    }

    // MARK: AI

    private var coachCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("Hy4 教练")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Theme.ink)
                if store.coachLoading { ProgressView().scaleEffect(0.7) }
                Spacer(minLength: 0)
                if !store.coachLoading {
                    Button(store.coachText == nil ? "分析" : "重新分析") {
                        store.loadCoach(force: true)
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Theme.primary)
                }
            }

            if let text = store.coachText {
                Text(text)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let error = store.coachError {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.sub)
                    .fixedSize(horizontal: false, vertical: true)
                Button("填 Hy4 接入信息 →") { editing = true }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.primary)
            } else {
                Text("Hy4 正在看最近的背诵情况…")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.sub)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 14)
    }

    // MARK: 接入设置

    private var settingsEntry: some View {
        Button { editing = true } label: {
            HStack(spacing: 6) {
                Image(systemName: "slider.horizontal.3")
                Text(CoachService.isConfigured ? "Hy4 接入：已配置" : "Hy4 接入：未配置")
                Spacer(minLength: 0)
                Text("›")
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(Theme.sub)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.surface))
        }
        .buttonStyle(.plain)
    }

    /// 自测：不用真等三天，一键把上次打开日期挪到 3 天前再排一遍
    private var gapTestEntry: some View {
        Button {
            store.simulateGap()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                Text("自测：模拟断更 3 天")
                Spacer(minLength: 0)
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundColor(Theme.sub.opacity(0.85))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.surface.opacity(0.7)))
        }
        .buttonStyle(.plain)
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Hy4 接入（OpenAI 兼容接口）")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Theme.ink)

            field("Base URL", text: $baseURL, placeholder: CoachService.defaultBase)
            field("模型名", text: $model, placeholder: "hy4-flash（推荐）/ hy4 / hy3")
            field("API Key", text: $token, placeholder: "sk-…", secure: true)

            HStack(spacing: 8) {
                Button("保存") {
                    CoachService.baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    CoachService.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
                    CoachService.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
                    editing = false
                    store.loadCoach(force: true)
                }
                .buttonStyle(SoftButtonStyle(height: 38))

                Button("取消") {
                    baseURL = CoachService.baseURL
                    model = CoachService.model
                    token = CoachService.token
                    editing = false
                }
                .buttonStyle(SoftButtonStyle(color: Theme.sub, height: 38))
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 14)
    }

    private func field(_ title: String, text: Binding<String>, placeholder: String,
                       secure: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(Theme.sub)
            if secure {
                SecureField(placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 12))
            } else {
                TextField(placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 12))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.chip.opacity(0.55)))
    }

    // MARK: 开始

    private var startBar: some View {
        Button {
            store.startTodayPlan()
            dismiss()
        } label: {
            Text("按这个方案开始 · \(store.plan.queue.count) 张")
        }
        .buttonStyle(PrimaryButtonStyle())
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.ultraThinMaterial)
    }
}

// MARK: - 全局设置中心（首页左上角齿轮）

/// 从「今日方案」扩展而来：四模块总览 + Hy4 分析 + 版本 / 教材 / API Key 管理。
/// 每天首次进入模块先弹这里确认方案，之后可从首页齿轮随时打开。
struct SettingsSheet: View {
    /// 词库版本从 bundle 的 Words.json 读，避免改 WordBank 的公开接口
    private static let bankVersion: String = {
        guard let url = Bundle.main.url(forResource: "Words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let v = raw["version"] else { return "—" }
        return "\(v)"
    }()

    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var baseURL = CoachService.baseURL
    @State private var model = CoachService.model
    @State private var token = CoachService.token
    @State private var editingAPI = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    overviewCard
                    coachCard
                    apiCard
                    materialsCard
                    versionCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("设置 · 今日方案")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.primary)
                }
            }
            .safeAreaInset(edge: .bottom) { startBar }
            .onAppear {
                store.globalSnapshot = store.globalSnapshot ?? GlobalCoachSnapshot.load()
                store.ensureDailyCoach()
            }
        }
    }

    // MARK: 四模块总览

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今日方案 · 四模块")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(Theme.ink)
                Spacer(minLength: 0)
                Text(store.globalSnapshot?.date ?? "")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Theme.sub)
            }

            if let s = store.globalSnapshot {
                HStack(spacing: 8) {
                    tallyCell("\(s.gapDays)", "天没打开",
                              s.gapDays >= SmartPlanner.gapStopNewDays ? Theme.warn : Theme.sub)
                    tallyCell("\(s.totalDue)", "张到期", Theme.primary)
                    tallyCell("\(s.totalGraduated)", "张固化", Theme.primary)
                    tallyCell("\(s.streak)", "连续天", Theme.sub)
                }

                ForEach(s.modules, id: \.name) { m in
                    HStack(spacing: 8) {
                        Text(m.name)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Theme.ink)
                            .frame(width: 72, alignment: .leading)
                        Text("已学 \(m.studied)/\(m.total)")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.sub)
                        Spacer(minLength: 2)
                        Text("到期 \(m.due)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(m.due > 0 ? Theme.warn : Theme.sub)
                    }
                }

                Divider()
                Text(s.headline)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.primary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("正在汇总四个模块…")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.sub)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 16)
    }

    private func tallyCell(_ value: String, _ label: String, _ tint: Color) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 17, weight: .heavy, design: .rounded))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundColor(Theme.sub)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.chip.opacity(0.5)))
    }

    // MARK: Hy4 分析

    private var coachCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("Hy4 教练 · 四模块分析")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Theme.ink)
                if store.globalCoachLoading { ProgressView().scaleEffect(0.7) }
                Spacer(minLength: 0)
                Button("重新分析") { store.ensureDailyCoach(force: true) }
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Theme.primary)
                    .disabled(store.globalCoachLoading)
            }

            if let text = store.globalCoach?.detail {
                Text(text)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.ink)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let error = store.globalCoachError {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.sub)
                    .fixedSize(horizontal: false, vertical: true)
                Button("填写 Hy4 接入信息 →") { editingAPI = true }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.primary)
            } else {
                Text("Hy4 正在看四个模块的背诵情况…")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.sub)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 14)
    }

    // MARK: AI 接入

    private var apiCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("AI API Token 管理")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Theme.ink)
                Spacer(minLength: 0)
                Text(CoachService.isConfigured ? "已配置" : "未配置")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(CoachService.isConfigured ? Theme.primary : Theme.warn)
            }

            if editingAPI {
                settingsField("Base URL", text: $baseURL, placeholder: CoachService.defaultBase)
                settingsField("模型名", text: $model, placeholder: "hy4-flash（推荐）")
                settingsField("API Key", text: $token, placeholder: "sk-…", secure: true)
                HStack(spacing: 8) {
                    Button("保存并重分析") {
                        CoachService.baseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        CoachService.model = model.trimmingCharacters(in: .whitespacesAndNewlines)
                        CoachService.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
                        editingAPI = false
                        store.refreshDailyCoach()
                    }
                    .buttonStyle(SoftButtonStyle(height: 38))
                    Button("取消") {
                        baseURL = CoachService.baseURL
                        model = CoachService.model
                        token = CoachService.token
                        editingAPI = false
                    }
                    .buttonStyle(SoftButtonStyle(color: Theme.sub, height: 38))
                }
            } else {
                Button { editingAPI = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "key.fill")
                        Text("编辑 Base URL / 模型 / Key")
                        Spacer(minLength: 0)
                        Text("›")
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Theme.sub)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.chip.opacity(0.5)))
                }
                .buttonStyle(.plain)
                Text("当前模型：\(CoachService.model) · 端点：\(CoachService.baseURL)")
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.sub)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 14)
    }

    private func settingsField(_ title: String, text: Binding<String>,
                               placeholder: String, secure: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(Theme.sub)
            if secure {
                SecureField(placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 12))
            } else {
                TextField(placeholder, text: text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 12))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.chip.opacity(0.55)))
    }

    // MARK: 教材信息

    private var materialsCard: some View {
        let words = WordBank.shared
        let sci = ScienceBank.shared
        return VStack(alignment: .leading, spacing: 7) {
            Text("教材信息")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Theme.ink)
            materialRow("法语", "En Avant · \(words.words(for: .enavant).count) 词 / 简明法语 · \(words.words(for: .simple).count) 词")
            materialRow("生物", "七、八年级 · \(sci.bioPoints.count) 知识点")
            materialRow("化学", "八年级 · \(sci.chemPoints.count) 知识点 / \(sci.formulas.count) 公式")
            materialRow("排卡", "艾宾浩斯 7 阶段 · 断更 3 天自动收口")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 14)
    }

    private func materialRow(_ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(title)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(Theme.primary)
                .frame(width: 36, alignment: .leading)
            Text(detail)
                .font(.system(size: 11.5))
                .foregroundColor(Theme.sub)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: 版本信息

    private var versionCard: some View {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        let name = info?["CFBundleDisplayName"] as? String ?? "BELLA 助手"
        return VStack(alignment: .leading, spacing: 6) {
            Text("版本信息")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Theme.ink)
            HStack {
                Text("应用")
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.sub)
                Spacer(minLength: 0)
                Text(name)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Theme.ink)
            }
            HStack {
                Text("版本")
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.sub)
                Spacer(minLength: 0)
                Text("\(version) (\(build))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Theme.ink)
            }
            HStack {
                Text("题库版本")
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.sub)
                Spacer(minLength: 0)
                Text(Self.bankVersion)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Theme.ink)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(radius: 18, padding: 14)
    }

    // MARK: 开始

    private var startBar: some View {
        Button {
            dismiss()
        } label: {
            Text("知道了，开始背诵")
        }
        .buttonStyle(PrimaryButtonStyle())
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.ultraThinMaterial)
    }
}
