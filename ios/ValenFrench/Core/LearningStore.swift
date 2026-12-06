import Foundation
import CoreGraphics
import Combine



enum ScreenPage {
    case home, study, settings, analytics
}

enum StudyTab: String, CaseIterable {
    case card, points, quiz, reference, plan, explain

    var label: String {
        switch self {
        case .card: return "每日背诵"
        case .points: return "知识点"
        case .quiz: return "自测"
        case .reference: return "变位表"
        case .plan: return "复习计划"
        case .explain: return "讲解"
        }
    }
}

enum AnswerInput {
    case keyboard, handwriting
}



struct ModuleRow: Identifiable {
    let id: String
    let name: String
    let code: String
    let colorHex: String
    let tintHex: String
    let kind: ModuleKind
    let total: Int
    let studied: Int
    let due: Int
    let graduated: Int
    let percent: Int
    let desc: String
    let enabled: Bool
}

struct Totals {
    var total = 0
    var studied = 0
    var due = 0
    var graduated = 0
}

struct TaskRow: Identifiable {
    let id: String
    let index: Int
    let title: String
    let moduleName: String
    let activity: Activity
    let minutes: Int
    let done: Int
    let target: Int
    let reason: String
    let completed: Bool
}

struct TodaySummary {
    var done = 0
    var total = 0
    var minutes = 0
    var budget = 0
}

struct RingInfo {
    var done = 0
    var total = 1
    var percent = 0
    var label = ""
    var unit = ""
}

struct RingSet {
    var today = 0
    var memory = 0
    var solid = 0
}

struct CardModel {
    let item: Item
    let stage: String
    let title: String
    let subtitle: String
    let definition: String
    let expression: String
    let note: String
    let meta: String
    let defLabel: String
    let exprLabel: String
    let pos: String
    let lcTip: String
    let keywords: [Keyword]
    var isWord: Bool { item.kind == .word }
    var formula: String { item.formula ?? "" }
}

struct PointRow: Identifiable {
    let id: String
    let meta: String
    let cn: String
    let en: String
}

struct BucketRow: Identifiable {
    let id: String
    let label: String
    let count: Int
}

struct PlanRow: Identifiable {
    let id: String
    let label: String
    let sub: String
    let stage: String
}

struct QuestionView {
    var prompt: String
    var answer: String
    var choices: [Choice]
    var itemId: String
    var answered: Bool
    var picked: String?
    var correct: Bool
    var verdict: Verdict
    var kind: String
    var stage: String
    var example: String
}

struct Screen {
    var page: ScreenPage = .home
    var tab: StudyTab = .card
    var student = "Bella"
    var studentUpper = "BELLA"
    var navTitle = ""
    var navSub = ""
    var moduleName = ""
    var moduleCode = ""
    var moduleColor = "#0d7a50"
    var moduleKind: ModuleKind = .french
    var moduleId = "enavant"
    var menusOpen = false
    var modules: [ModuleRow] = []
    var totals = Totals()
    var tasks: [TaskRow] = []
    var today = TodaySummary()
    var ring = RingInfo()
    var rings = RingSet()
    var card: CardModel?

    var cardFront: CardModel?
    var cardBack: CardModel?
    var cardFaceLabel = ""
    var cardPane = false
    var grammar: [GrammarSection] = []
    var points: [PointRow] = []
    var groups: [BucketRow] = []
    var dueCount = 0
    var filterLabel = ""
    var filterId = "due"
    var list: [PlanRow] = []
    var limit = 30
    var hasMorePoints = false
    var hasMoreList = false
    var verbs: [String] = []
    var tenses: [String] = []
    var verbForms: [String] = []
    var persons: [String] = []
    var verbName = ""
    var verbCn = ""
    var verbGroup = ""
    var tenseLabel = ""
    var verbIndex = 0
    var tenseIndex = 0
    var analytics = Analytics(curve: [], stages: [], pending: 0, due: 0, recent: [])
    var question: QuestionView?
    var minutes = 30
    var streak = 1
    var days = 0
    var todayKey = ""
    var detail: Item?
    var notice = ""
    var wayLabel = ""
    var inputLabel = ""
    var quizTag = ""
    var configOpen = false
    var way: Way = .choice
    var quizKind: QuizKind = .point
    var inputMode: AnswerInput = .keyboard
    var seconds = 3
    var deckEmpty = false
    var timed = false
    var paused = false
    var countdown = 0
    var flip = false
}



protocol LearningStorage {
    func load() -> LearningDatabase?
    func save(_ database: LearningDatabase)
}

struct UserDefaultsStorage: LearningStorage {
    let key = "valen.learning.db.v3"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func load() -> LearningDatabase? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LearningDatabase.self, from: data)
    }

    func save(_ database: LearningDatabase) {
        guard let data = try? JSONEncoder().encode(database) else { return }
        defaults.set(data, forKey: key)
    }
}



@MainActor
final class LearningStore: ObservableObject {
    @Published private(set) var screen = Screen()
    @Published var typedAnswer = ""
    @Published var explainDraft = ""
    @Published var inkStrokes: [[CGPoint]] = []
    @Published var busyEvaluating = false
    @Published var evaluation: String?
    @Published var evaluationError: String?

    let catalog: Catalog
    private let storage: LearningStorage
    private var database: LearningDatabase
    private var timer: Timer?
    private var questionSerial = 0
    private var currentDeck: [Item] = []
    private var strokeFinished = true


    private var page: ScreenPage = .home
    private var tab: StudyTab = .card
    private var moduleId = "enavant"
    private var menuOpen = false
    private var index = 0
    private var flip = false
    private var queue: [String]?
    private var taskId: String?
    private var filter: Bucket = .due
    private var limit = 30
    private var way: Way = .choice
    private var quizKind: QuizKind = .point
    private var inputMode: AnswerInput = .keyboard
    private var seconds = 3
    private var configOpen = false
    private var question: QuizQuestion?
    private var asked: [String] = []
    private var detail: Item?
    private var verb = 0
    private var tense = 0
    private var notice = ""
    private var timed = false
    private var paused = false
    private var countdown = 0

    init(catalog: Catalog = .loadBundled(), storage: LearningStorage = UserDefaultsStorage()) {
        self.catalog = catalog
        self.storage = storage
        var loaded = storage.load() ?? LearningDatabase.fresh()
        for name in ["Bella", "Valen"] {
            guard var profile = loaded.profiles[name] else { continue }
            Planner.hydrate(&profile, name: name)
            loaded.profiles[name] = profile
        }
        if !loaded.migratedLegacy {
            var bella = loaded.profiles["Bella"] ?? Profile()
            LegacyMigration.apply(LegacyMigration.load(), to: &bella, catalog: catalog)
            loaded.profiles["Bella"] = bella
            loaded.migratedLegacy = true
        }
        database = loaded
        rebuild()
    }



    var student: String { database.student }

    var profileBase: String { profile.settings.base }

    private var profile: Profile {
        get { database.profiles[database.student] ?? Profile() }
        set { database.profiles[database.student] = newValue }
    }

    private func commit(recompute: Bool = true) {
        storage.save(database)
        if recompute { rebuild() }
    }

    var module: LearningModule {
        catalog.modules[moduleId] ?? catalog.modules["enavant"]!
    }



    private func rebuild() {
        let now = Clock.now()
        let module = self.module
        let plan = Planner.daily(&self.profile, catalog.modules, now)
        let profile = self.profile

        var screen = Screen()
        screen.page = page
        screen.tab = tab
        screen.student = database.student
        screen.studentUpper = database.student.uppercased()
        screen.navTitle = database.student + " 助手"
        screen.navSub = page == .study ? module.name : ""
        screen.moduleId = module.id
        screen.moduleName = module.name
        screen.moduleCode = module.code
        screen.moduleColor = module.colorHex
        screen.moduleKind = module.kind
        screen.menusOpen = menuOpen
        screen.modules = Catalog.order.compactMap { id in moduleRow(id, profile) }
        screen.totals = screen.modules.reduce(into: Totals()) { totals, row in
            totals.total += row.total
            totals.studied += row.studied
            totals.due += row.due
            totals.graduated += row.graduated
        }


        screen.tasks = plan.tasks.enumerated().map { offset, task in
            TaskRow(id: task.id, index: offset, title: task.title,
                    moduleName: catalog.modules[task.moduleId]?.name ?? task.moduleId,
                    activity: task.activity, minutes: task.minutes, done: Planner.count(task),
                    target: task.target, reason: task.reason, completed: task.status == .completed)
        }
        let doneTasks = screen.tasks.filter { $0.completed }
        screen.today = TodaySummary(done: doneTasks.count, total: screen.tasks.count,
                                    minutes: doneTasks.reduce(0) { $0 + $1.minutes },
                                    budget: plan.budget)


        var work = profile
        let queueInfo = Engine.ensurePlan(module, &work, now)
        let deck = deckItems(profile: work, module: module, plan: queueInfo, now: now)
        self.profile = work
        currentDeck = deck
        screen.deckEmpty = deck.isEmpty
        screen.flip = flip
        let doneToday = Engine.todayDone(module, profile, now)
        let queueTotal = max(1, queueInfo.queue.count)
        screen.ring = RingInfo(done: doneToday, total: queueTotal,
                               percent: min(100, Int((Double(doneToday) / Double(queueTotal) * 100).rounded())),
                               label: module.kind == .french ? String(max(1, profile.streak)) : String(doneToday),
                               unit: module.kind == .french ? "天" : "今日")
        screen.rings = RingSet(
            today: min(100, Int((Double(doneTasks.count) / Double(max(1, screen.tasks.count)) * 100).rounded())),
            memory: Int((Double(screen.totals.studied) / Double(max(1, screen.totals.total)) * 100).rounded()),
            solid: Int((Double(screen.totals.graduated) / Double(max(1, screen.totals.total)) * 100).rounded())
        )


        let cardItem = index < deck.count ? deck[index] : nil
        let front = cardModel(cardItem, profile: profile, english: false)
        let back = cardModel(cardItem, profile: profile, english: true)
        screen.cardFront = front
        screen.cardBack = back
        screen.card = flip ? back : front
        screen.cardFaceLabel = flip
            ? (module.kind == .french ? "例句 · 用法" : "英文 · 补充")
            : (module.kind == .french ? "词汇 · 记忆" : "知识点 · 记忆")
        screen.cardPane = page == .study && (tab == .card || (tab == .reference && module.kind != .french))


        screen.grammar = module.id == "enavant" ? catalog.grammarEnavant
            : (module.id == "simple" ? catalog.grammarSimple : [])
        screen.points = module.points.prefix(limit).map { item in
            PointRow(id: item.id, meta: metaText(item), cn: item.cn, en: item.en ?? "")
        }
        screen.hasMorePoints = screen.points.count >= limit


        let buckets = Engine.groups(module, profile, now)
        screen.groups = Bucket.allCases.map { BucketRow(id: $0.rawValue, label: $0.label, count: buckets[$0].count) }
        screen.dueCount = buckets.due.count
        screen.filterId = filter.rawValue
        screen.filterLabel = filter.label
        screen.limit = limit
        screen.list = buckets[filter].prefix(limit).map { item in
            let stage = (item.kind == .formula ? "公式 · " : "") + Engine.stageLabel(profile.memory[item.id])
            return PlanRow(id: item.id, label: item.fr ?? item.cn,
                           sub: item.kind == .word ? item.cn : (item.kind == .formula ? (item.expr ?? "") : (item.en ?? "")),
                           stage: stage)
        }
        screen.hasMoreList = screen.list.count >= limit


        let verbs = catalog.verbs
        screen.verbs = verbs.map { $0.name + " · " + $0.cn }
        screen.tenses = catalog.tenseNames
        screen.persons = catalog.persons
        let verbIndex = min(verb, max(0, verbs.count - 1))
        let tenseIndex = min(tense, max(0, catalog.tenseNames.count - 1))
        screen.verbIndex = verbIndex
        screen.tenseIndex = tenseIndex
        if verbs.indices.contains(verbIndex) {
            let current = verbs[verbIndex]
            let label = catalog.tenseNames.indices.contains(tenseIndex) ? catalog.tenseNames[tenseIndex] : ""
            screen.verbName = current.name
            screen.verbCn = current.cn
            screen.verbGroup = current.group
            screen.tenseLabel = label
            screen.verbForms = current.tenses[label] ?? []
        }


        screen.way = way
        screen.quizKind = quizKind
        screen.inputMode = inputMode
        screen.seconds = seconds
        screen.wayLabel = way == .recall ? "默写" : "四选一"
        screen.inputLabel = inputMode == .handwriting ? "手写" : "键盘"
        screen.quizTag = way == .recall ? "独立默写"
            : (module.kind == .french ? "法中互译" : (quizKind == .formula ? "公式配对" : "术语互译"))
        if let question {
            screen.question = QuestionView(
                prompt: question.prompt,
                answer: question.answer,
                choices: question.choices.enumerated().map { offset, choice in
                    let letter = String(UnicodeScalar(UInt8(65 + offset)))
                    return Choice(id: choice.id, label: letter + ". " + choice.label)
                },
                itemId: question.item.id,
                answered: question.answered,
                picked: question.selected,
                correct: question.selected == question.item.id,
                verdict: question.verdict ?? .skipped,
                kind: question.kind,
                stage: Engine.stageLabel(profile.memory[question.item.id]),
                example: question.item.example ?? ""
            )
        }

        screen.analytics = Analytics.build(profile, catalog.modules, catalog: catalog)
        screen.minutes = profile.settings.dailyMinutes
        screen.streak = max(1, profile.streak)
        screen.days = profile.days.count
        screen.todayKey = Clock.dateKey(now)
        screen.detail = detail
        screen.notice = notice
        screen.configOpen = configOpen
        screen.timed = timed
        screen.paused = paused
        screen.countdown = countdown
        self.screen = screen
    }

    private func moduleRow(_ id: String, _ profile: Profile) -> ModuleRow? {
        guard let module = catalog.modules[id] else { return nil }
        let stats = Engine.stats(module, profile)
        let desc: String
        if module.kind == .french {
            desc = "法语 · \(module.points.count) 词"
        } else {
            let book = id == "bio" ? "七＋八年级 · " : (id == "chem" ? "八年级 · " : "")
            desc = book + "\(module.points.count) 知识点 / \(module.formulas.count) 公式"
        }
        return ModuleRow(id: id, name: module.name, code: module.code,
                         colorHex: module.colorHex, tintHex: tint(module.colorHex, 0.12),
                         kind: module.kind, total: stats.total, studied: stats.studied,
                         due: stats.due, graduated: stats.graduated,
                         percent: stats.total == 0 ? 0 : Int((Double(stats.studied) / Double(stats.total) * 100).rounded()),
                         desc: desc, enabled: profile.settings.enabledModules.contains(id))
    }

    private func tint(_ hex: String, _ alpha: Double) -> String {
        let value = UInt32(String(hex.dropFirst()), radix: 16) ?? 0
        let r = (value >> 16) & 0xFF, g = (value >> 8) & 0xFF, b = value & 0xFF
        return String(format: "rgba(%d,%d,%d,%.2f)", r, g, b, alpha)
    }

    private func metaText(_ item: Item) -> String {
        switch item.kind {
        case .word:
            return item.source == "simple"
                ? "第\(item.lesson ?? item.unit)课"
                : "Unit \(item.unit)" + (item.theme.map { " · " + $0 } ?? "")
        case .formula:
            return "公式"
        case .point:
            return (item.book ?? "") + (item.chapter.map { " · " + $0 } ?? "")
        }
    }

    private func cardModel(_ item: Item?, profile: Profile, english: Bool) -> CardModel? {
        guard let item else { return nil }
        let title: String
        if let fr = item.fr { title = fr }
        else { title = english ? (item.en ?? item.cn) : item.cn }
        let subtitle: String
        if item.fr != nil { subtitle = item.cn }
        else { subtitle = english ? item.cn : (item.en ?? "") }
        return CardModel(
            item: item,
            stage: Engine.stageLabel(profile.memory[item.id]),
            title: title,
            subtitle: subtitle,
            definition: english ? (item.defEn ?? "") : (item.defCn ?? ""),
            expression: english ? (item.exprEn ?? "") : (item.expr ?? ""),
            note: english ? (item.noteEn ?? "") : (item.noteCn ?? ""),
            meta: metaText(item),
            defLabel: english ? "英文解释" : "中文解释",
            exprLabel: english ? "英文表达" : "中文表达",
            pos: item.pos ?? "",
            lcTip: item.lcTip ?? "",
            keywords: item.keywords
        )
    }

    private func deckItems(profile: Profile, module: LearningModule, plan: ModulePlan, now: Double) -> [Item] {
        if let queue { return queue.compactMap { catalog.item($0) } }
        if tab == .reference && module.kind == .science { return module.formulas }
        let today = Clock.dateKey(now)
        return plan.queue
            .compactMap { id in module.all.first { $0.id == id } }
            .filter { Clock.dateKey(profile.memory[$0.id]?.lastReview ?? 0) != today }
    }



    func toggleMenu() {
        notice = ""
        menuOpen.toggle()
        rebuild()
    }

    func goHome() {
        notice = ""
        page = .home
        taskId = nil
        menuOpen = false
        rebuild()
    }

    func openSettings() {
        notice = ""
        page = .settings
        menuOpen = false
        rebuild()
    }

    func openAnalytics() {
        notice = ""
        page = .analytics
        menuOpen = false
        rebuild()
    }

    func changeStudent(_ name: String) {
        guard ["Bella", "Valen"].contains(name) else { return }
        database.student = name
        taskId = nil
        queue = nil
        question = nil
        page = .settings
        commit()
    }

    func setMinutes(_ minutes: Int) {
        var profile = self.profile
        profile.settings.dailyMinutes = max(10, min(60, minutes))
        self.profile = profile
        _ = Planner.daily(&self.profile, catalog.modules, Clock.now(), force: true)
        commit()
    }

    func openModule(_ id: String) {
        notice = ""
        guard catalog.modules[id] != nil else { return }
        moduleId = id
        page = .study
        tab = .card
        queue = nil
        index = 0
        taskId = nil
        menuOpen = false
        flip = false
        commit()
    }

    func selectTab(_ value: StudyTab) {
        notice = ""
        tab = value
        menuOpen = false
        index = 0
        queue = nil
        detail = nil
        if value == .quiz {
            asked = []
            makeQuestion()
        }
        commit()
    }

    func openTask(_ id: String) {
        notice = ""
        var profile = self.profile
        let plan = Planner.daily(&profile, catalog.modules, Clock.now())
        self.profile = profile
        guard let task = plan.tasks.first(where: { $0.id == id }), task.status != .completed else { return }
        moduleId = task.moduleId
        menuOpen = false
        taskId = task.id
        let done = Set(task.evidence.map { $0.itemId })
        queue = task.itemIds.filter { !done.contains($0) }
        page = .study
        index = 0
        flip = false
        way = .recall
        switch task.activity {
        case .quiz:
            tab = .quiz
            makeQuestion()
        case .expression:
            tab = .explain
            detail = queue?.first.flatMap { catalog.item($0) }
        case .cards:
            tab = .card
        }
        commit()
    }

    func flipCard() { flip.toggle(); rebuild() }

    func previousCard() { index = max(0, index - 1); flip = false; rebuild() }

    func nextCard() { index += 1; flip = false; rebuild() }

    func rate(remember: Bool) {
        notice = ""
        var profile = self.profile
        guard index < currentDeck.count else { return }
        let item = currentDeck[index]
        Engine.rate(&profile, item, remember: remember)
        self.profile = profile
        if let taskId, let event = profile.events.last {
            _ = Planner.advance(&self.profile, taskId: taskId, event: event, catalog.modules)
        }
        index += 1
        flip = false
        commit()
    }

    func selectFilter(_ bucket: Bucket) { filter = bucket; limit = 30; rebuild() }

    func loadMore() { limit += 30; rebuild() }

    func browse(_ id: String) {
        let buckets = Engine.groups(module, profile, Clock.now())
        let ids = buckets[filter].map { $0.id }
        queue = ids
        index = max(0, ids.firstIndex(of: id) ?? 0)
        tab = .card
        flip = false
        commit()
    }

    func showDetail(_ id: String?) {
        detail = id.flatMap { catalog.item($0) }
        rebuild()
    }

    func toggleConfig() { configOpen.toggle(); rebuild() }

    func setWay(_ value: Way) {
        way = value
        seconds = value == .recall ? 15 : 3
        makeQuestion()
        commit()
    }

    func setQuizKind(_ value: QuizKind) { quizKind = value; makeQuestion(); commit() }

    func setInputMode(_ value: AnswerInput) { inputMode = value; rebuild() }

    func setSeconds(_ value: Int) { seconds = max(1, min(300, value)); rebuild() }



    private func makeQuestion() {
        guard page == .study || page == .home else { return }
        var generator = SystemRandomNumberGenerator()
        question = Engine.question(module: module, way: way, kind: quizKind,
                                   seen: asked, candidateIds: queue, rng: &generator)
        typedAnswer = ""
        inkStrokes = []
        if let question {
            questionSerial += 1
            self.question?.version = questionSerial
            asked.append(question.item.id)
        }
    }

    func submitTypedAnswer() {
        notice = ""
        guard var question, !question.answered else { return }
        var profile = self.profile
        if inputMode == .handwriting && way == .recall {
            guard !inkStrokes.isEmpty else { notice = "请先手写答案"; rebuild(); return }
            question.answered = true
            question.verdict = .pending
            self.question = question
            let event = Engine.log(&profile, question.item, event: Engine.EventInput(
                origin: "quiz", verdict: .pending, assessment: .pending,
                method: "handwriting", dimension: "expression", answer: "手写待核对"))
            self.profile = profile
            if let taskId { _ = Planner.advance(&self.profile, taskId: taskId, event: event, catalog.modules) }
            commit()
            return
        }
        guard let verdict = Recall.judge(typedAnswer, question.answer, question.kind) else {
            notice = "先写出答案"
            rebuild()
            return
        }
        question.answered = true
        question.verdict = verdict
        self.question = question
        let remember = verdict == .right || verdict == .near
        Engine.rate(&profile, question.item, remember: remember, Clock.now(), origin: "quiz",
                    verdict: verdict, method: "recall", assessment: .objective, answer: typedAnswer)
        self.profile = profile
        if let taskId, let event = profile.events.last {
            _ = Planner.advance(&self.profile, taskId: taskId, event: event, catalog.modules)
        }
        commit()
    }

    func choose(_ id: String) {
        notice = ""
        guard var question, !question.answered else { return }
        var profile = self.profile
        question.answered = true
        question.selected = id
        question.verdict = id == question.item.id ? .right : .wrong
        self.question = question
        Engine.rate(&profile, question.item, remember: question.verdict == .right, Clock.now(),
                    origin: "quiz", verdict: question.verdict, method: "recognition",
                    assessment: .objective, answer: id)
        self.profile = profile
        if let taskId, let event = profile.events.last {
            _ = Planner.advance(&self.profile, taskId: taskId, event: event, catalog.modules)
        }
        commit()
    }

    func nextQuestion() { makeQuestion(); commit() }

    func handleTimeout() {
        guard var question, !question.answered else { return }
        if !typedAnswer.trimmingCharacters(in: .whitespaces).isEmpty || !inkStrokes.isEmpty {
            submitTypedAnswer()
            return
        }
        question.answered = true
        question.verdict = .skipped
        self.question = question
        commit()
    }



    func startExplain(_ id: String?) {
        detail = id.flatMap { catalog.item($0) } ?? screen.card?.item
        tab = .explain
        commit()
    }

    func saveExplanation() {
        notice = ""
        guard let item = detail ?? screen.card?.item else { return }
        let text = explainDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { notice = "先写出自己的解释"; rebuild(); return }
        var profile = self.profile
        let event = Engine.log(&profile, item, event: Engine.EventInput(
            origin: "expression", verdict: .pending, assessment: .pending,
            method: "free-explanation", dimension: "expression", answer: text))
        self.profile = profile
        if let taskId { _ = Planner.advance(&self.profile, taskId: taskId, event: event, catalog.modules) }
        notice = "解释已保存，待核对"
        explainDraft = ""
        commit()
    }

    func retest() {
        guard let item = detail ?? screen.card?.item else { return }
        queue = [item.id]
        tab = .quiz
        way = .recall
        asked = []
        makeQuestion()
        commit()
    }

    func setVerb(_ value: Int) { verb = value; rebuild() }

    func setTense(_ value: Int) { tense = value; rebuild() }



    func toggleTimer() {
        if !timed {
            startTimer()
        } else if paused {
            startTimer()
        } else {
            paused = true
            timer?.invalidate()
            timer = nil
        }
        rebuild()
    }

    private func startTimer() {
        timed = true
        paused = false
        countdown = seconds
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        timed = false
        paused = false
        rebuild()
    }

    private func tick() {
        guard timed, !paused else { return }
        countdown -= 1
        if countdown <= 0 {
            timer?.invalidate()
            timer = nil
            handleTimeout()
            countdown = seconds
            timed = false
        }
        rebuild()
    }

    func cancelTimer() { stopTimer() }



    func exportArchive() -> Data? {
        try? JSONEncoder().encode(Planner.archive(profile, database.student))
    }

    func importArchive(_ data: Data) throws {
        notice = ""
        let restored = try Planner.validateArchive(data, catalog.modules)
        database.profiles[restored.learner] = restored.profile
        notice = "已恢复 \(restored.learner) 的学习记录"
        commit()
    }



    func evaluateWithCoach() async {
        guard !busyEvaluating else { return }
        busyEvaluating = true
        evaluation = nil
        evaluationError = nil
        let settings = profile.settings
        do {
            evaluation = try await CoachService.evaluate(base: settings.base, model: settings.model,
                                                         summary: snapshotSummary())
        } catch {
            evaluationError = error.localizedDescription
        }
        busyEvaluating = false
    }

    func snapshotSummary() -> [String: Any] {
        let analytics = screen.analytics
        return [
            "minutes": screen.minutes,
            "due": analytics.due,
            "pending": analytics.pending,
            "curve": analytics.curve.map { ["label": $0.label, "total": $0.total, "right": $0.right] },
            "recent": analytics.recent.prefix(20).map { ["item": $0.label, "result": $0.result, "method": $0.method] },
        ]
    }

    func clearNotice() { notice = ""; rebuild() }



    func appendInk(_ point: CGPoint) {
        if strokeFinished || inkStrokes.isEmpty {
            inkStrokes.append([point])
            strokeFinished = false
        } else {
            inkStrokes[inkStrokes.count - 1].append(point)
        }
    }

    func endStroke() { strokeFinished = true }

    func clearInk() {
        inkStrokes = []
        strokeFinished = true
        notice = ""
        rebuild()
    }



    func setBase(_ base: String) {
        var profile = self.profile
        profile.settings.base = base.trimmingCharacters(in: .whitespacesAndNewlines)
        self.profile = profile
        commit(recompute: false)
    }

    func setModel(_ model: String) {
        var profile = self.profile
        profile.settings.model = model
        self.profile = profile
        commit(recompute: false)
    }
}
