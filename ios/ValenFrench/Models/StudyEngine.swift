import Foundation

/// study.js 的 Swift 移植：纯逻辑、无 UI 依赖，便于单测
/// 1) 日期/间隔（间隔 ≥ 3 天触发强制自测）
/// 2) 每日新词队列（默认 20，按单元顺序从未学词中取）
/// 3) 动态调节额度（依据自测正确率 + 昨日完成率）
/// 4) 记忆阶段推进（艾宾浩斯 1/2/4/7/15/30/60 天）
enum StudyEngine {
    static let stageDays = [1, 2, 4, 7, 15, 30, 60]
    static let graduatedStage = stageDays.count
    static let defaultDaily = 20
    static let minDaily = 10
    static let maxDaily = 30
    static let forceGapDays = 3
    static let forceQuizQuestions = 10

    private static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }()

    // MARK: 日期工具（本地日期，避免 UTC 偏移）

    static func dayString(_ date: Date = Date()) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        let y = c.year ?? 1970
        let m = c.month ?? 1
        let d = c.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    /// 解析 yyyy-MM-dd，取当天中午，规避夏令时导致的 23/25 小时误差
    static func parseDay(_ string: String) -> Date? {
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        comps.hour = 12
        return calendar.date(from: comps)
    }

    static func daysBetween(_ from: String, _ to: String) -> Int {
        guard let a = parseDay(from), let b = parseDay(to) else { return 0 }
        return Int((b.timeIntervalSince(a) / 86_400).rounded())
    }

    static func startOfToday(_ date: Date = Date()) -> TimeInterval {
        calendar.startOfDay(for: date).timeIntervalSince1970
    }

    // MARK: 打开时的状态

    struct OpenState {
        let today: String
        let gap: Int
        let crossDay: Bool
        let forceQuiz: Bool
    }

    static func openState(plan: StudyPlan, now: Date = Date()) -> OpenState {
        let today = dayString(now)
        let gap = plan.lastOpenDate.isEmpty ? 0 : daysBetween(plan.lastOpenDate, today)
        return OpenState(today: today,
                         gap: gap,
                         crossDay: plan.today != today,
                         forceQuiz: !plan.lastOpenDate.isEmpty && gap >= forceGapDays)
    }

    // MARK: 动态额度

    static func adjustDaily(current: Int, accuracy: Double?, completion: Double?) -> Int {
        var n = current > 0 ? current : defaultDaily
        if let accuracy = accuracy {
            if accuracy >= 0.85 { n += 5 }
            else if accuracy < 0.6 { n -= 5 }
        }
        if let completion = completion, completion < 0.5 { n -= 5 }
        return max(minDaily, min(maxDaily, n))
    }

    // MARK: 今日新词队列

    static func pickNewWords(words: [Word], memory: [String: MemoryRecord], count: Int) -> [String] {
        var picked: [String] = []
        for word in words where picked.count < count {
            if memory[word.id] == nil { picked.append(word.id) }
        }
        return picked
    }

    // MARK: 记忆推进

    struct AdvanceResult {
        let stage: Int
        let dueAt: TimeInterval
        let lastReview: TimeInterval
        let graduated: Bool

        var intervalDays: Int {
            graduated ? 0 : stageDays[min(max(stage, 0), stageDays.count - 1)]
        }
    }

    static func advance(previous: MemoryRecord?, delta: Int, now: Date = Date()) -> AdvanceResult {
        let prevStage = previous?.stage ?? -1
        // 记住了：往下一档（1→2→4→7→15→30→60 天）
        // 忘记了：按艾宾浩斯「遗忘即重学」，直接回第 1 档（间隔 1 天），
        //         而不是只退一档——退一档会让 30 天的卡还挂 15 天，等于把错的记忆又锁死两周
        let stage = delta > 0
            ? min(graduatedStage, prevStage + 1)
            : 0
        let ts = now.timeIntervalSince1970
        let due: TimeInterval = stage >= graduatedStage
            ? 0
            : ts + Double(stageDays[min(stage, stageDays.count - 1)]) * 86_400
        return AdvanceResult(stage: stage, dueAt: due, lastReview: ts, graduated: stage >= graduatedStage)
    }
}

// MARK: - 每日智能排卡
/// 打开 App 时按「到期复习 + 新卡定额」排出今日卡组，断更后自动收口。
/// 规则是确定性的（无网络也能跑），AI 只负责复核和解释，不参与必须的调度。
/// 与小程序 study.js 的 planDeck 同构，下一轮移植时逐条对齐。
enum SmartPlanner {
    /// 一天最多背多少张到期卡：超了就先挑超期最久的，剩下的往后摊
    static let reviewCapBase = 40
    static let reviewCapMin = 20
    static let reviewCapMax = 80
    /// 断更达 3 天即停发新卡，先清旧账
    static let gapStopNewDays = 3

    struct Group: Hashable {
        let title: String
        let count: Int
        let why: String
    }

    struct Result {
        var reviewIDs: [String] = []
        var newIDs: [String] = []
        var newQuota = 0
        var reviewCap = 0
        /// 到期总数（含今天没排进来的）
        var backlog = 0
        /// 今天暂时不排、往后摊的到期数
        var deferred = 0
        /// 最久逾期多少天
        var overdueDays = 0
        var studied = 0
        var graduated = 0
        /// 各档张数，下标 = stage（末位是已固化）
        var stages: [Int] = []
        var headline = ""
        var groups: [Group] = []

        var isEmpty: Bool { reviewIDs.isEmpty && newIDs.isEmpty }
    }

    struct Input {
        var poolIDs: [String]
        var memory: [String: MemoryRecord]
        /// 可以作为新卡的候选（未学过，已按词库/课本顺序排好）
        var newCandidates: [String]
        var baseNewQuota: Int
        var accuracy: Double?
        var completion: Double?
        var gapDays: Int
        var now: Date = Date()
    }

    static func reviewCap(accuracy: Double?, completion: Double?, gapDays: Int) -> Int {
        var cap = reviewCapBase
        if let accuracy {
            if accuracy >= 0.85 { cap += 10 } else if accuracy < 0.6 { cap -= 10 }
        }
        if let completion, completion < 0.5 { cap -= 10 }
        if gapDays >= gapStopNewDays { cap -= 10 }
        return max(reviewCapMin, min(reviewCapMax, cap))
    }

    static func plan(_ input: Input) -> Result {
        var result = Result()
        let now = input.now.timeIntervalSince1970
        let today = StudyEngine.dayString(input.now)

        var due: [(id: String, dueAt: TimeInterval)] = []
        var hist = Array(repeating: 0, count: StudyEngine.stageDays.count + 1)
        for id in input.poolIDs {
            guard let record = input.memory[id] else { continue }
            hist[min(max(record.stage, 0), StudyEngine.stageDays.count)] += 1
            if record.isGraduated {
                result.graduated += 1
                continue
            }
            result.studied += 1
            if record.dueAt > 0, record.dueAt <= now {
                due.append((id, record.dueAt))
            }
        }
        result.stages = hist
        due.sort { $0.dueAt < $1.dueAt }

        result.backlog = due.count
        if let oldest = due.first {
            let day = StudyEngine.dayString(Date(timeIntervalSince1970: oldest.dueAt))
            result.overdueDays = max(0, StudyEngine.daysBetween(day, today))
        }

        result.reviewCap = reviewCap(accuracy: input.accuracy, completion: input.completion, gapDays: input.gapDays)
        result.reviewIDs = due.prefix(result.reviewCap).map(\.id)
        result.deferred = max(0, result.backlog - result.reviewIDs.count)

        // 断更三天以上：新卡全停，先把到期卡背回来；积压没清完前新卡压到 5 张以内
        var quota = max(0, input.baseNewQuota)
        if input.gapDays >= gapStopNewDays {
            quota = 0
        } else if result.deferred > 0 {
            quota = min(quota, 5)
        }
        result.newQuota = quota
        result.newIDs = Array(input.newCandidates.prefix(quota))

        result.headline = headline(for: result, gapDays: input.gapDays)
        result.groups = groups(for: result, gapDays: input.gapDays)
        return result
    }

    private static func headline(for result: Result, gapDays: Int) -> String {
        if gapDays >= gapStopNewDays {
            return "断更 \(gapDays) 天：先清 \(result.reviewIDs.count) 张到期卡，新卡暂停"
        }
        if result.deferred > 0 {
            return "到期积压 \(result.backlog) 张：今天先补最超期的 \(result.reviewIDs.count) 张"
        }
        if result.reviewIDs.isEmpty {
            return result.newIDs.isEmpty ? "今天没有待背内容" : "到期已清空：今天发 \(result.newIDs.count) 张新卡"
        }
        if result.newIDs.isEmpty {
            return "\(result.reviewIDs.count) 张到期复习，新卡已达上限"
        }
        return "\(result.reviewIDs.count) 张到期复习 + \(result.newIDs.count) 张新卡"
    }

    private static func groups(for result: Result, gapDays: Int) -> [Group] {
        var list: [Group] = []
        if !result.reviewIDs.isEmpty {
            let why: String
            if result.deferred > 0 {
                why = "按超期天数从久到近挑 \(result.reviewIDs.count) 张，剩下 \(result.deferred) 张明后天按到期顺序补"
            } else if result.overdueDays >= 2 {
                why = "其中超期最久的已欠 \(result.overdueDays) 天，先背它们"
            } else {
                why = "艾宾浩斯到期的卡，趁记忆还没掉队"
            }
            list.append(Group(title: "到期复习", count: result.reviewIDs.count, why: why))
        }
        if result.newIDs.isEmpty {
            if gapDays >= gapStopNewDays || result.deferred > 0 {
                list.append(Group(title: "新卡暂停", count: 0,
                                  why: gapDays >= gapStopNewDays
                                    ? "断更 \(gapDays) 天，旧账清完再加新词"
                                    : "到期没清完，先不加新词，避免雪球越滚越大"))
            }
        } else {
            list.append(Group(title: "新卡", count: result.newIDs.count,
                              why: "按课本顺序发放（含之前没学完的部分），评完自动排下一次到期"))
        }
        return list
    }
}

// MARK: - AI 教练（OpenAI 兼容接口，Hy4）

/// 发给模型的体检数据。只带数据结论，不带原始词表，省 token 也避免隐私外泄。
struct CoachSnapshot {
    var subject: String
    var gapDays: Int
    var backlog: Int
    var deferred: Int
    var overdueDays: Int
    var reviewCount: Int
    var newCount: Int
    var reviewCap: Int
    var accuracy: Double?
    var completion: Double?
    var streak: Int
    var studiedTotal: Int
    var graduatedTotal: Int
    var stages: [Int]
    var headline: String

    private func percent(_ value: Double?) -> String {
        guard let value else { return "无数据" }
        return "\(Int((value * 100).rounded()))%"
    }

    var promptText: String {
        var lines: [String] = []
        lines.append("科目：\(subject)")
        lines.append("连续学习天数：\(streak) 天")
        lines.append("距上次打开：\(gapDays) 天")
        lines.append("已学 \(studiedTotal) 条，已固化 \(graduatedTotal) 条")
        lines.append("今天到期 \(backlog) 张，今日排入 \(reviewCount) 张，往后摊 \(deferred) 张，最久逾期 \(overdueDays) 天")
        lines.append("昨天完成率：\(percent(completion))；最近自测正确率：\(percent(accuracy))")
        let ladder = StudyEngine.stageDays.enumerated()
            .map { "\($0.element)天档 \(stages.indices.contains($0.offset) ? stages[$0.offset] : 0) 张" }
            .joined(separator: "，")
        lines.append("记忆阶段分布：\(ladder)，已固化 \(stages.last ?? 0) 张")
        lines.append("本地按艾宾浩斯排出的方案：\(headline)")
        return lines.joined(separator: "\n")
    }
}

// MARK: - 全局今日方案（四模块总览）

/// 单个模块的体检：EA / 简明法语 / 生物 / 化学各一条。
struct CoachModuleStat: Codable {
    var name: String
    var total: Int
    var studied: Int
    var graduated: Int
    var due: Int
    var newToday: Int
}

/// 一次 Hy4 分析覆盖全部模块，不再只看法语。所有数据直接读 UserDefaults，
/// 与 HomeSnapshot 同口径，避免依赖 ScienceView 的 @StateObject 生命周期。
struct GlobalCoachSnapshot: Codable {
    var date: String
    var modules: [CoachModuleStat]
    var gapDays: Int
    var streak: Int
    var headline: String

    var totalDue: Int { modules.reduce(0) { $0 + $1.due } }
    var totalStudied: Int { modules.reduce(0) { $0 + $1.studied } }
    var totalGraduated: Int { modules.reduce(0) { $0 + $1.graduated } }

    var promptText: String {
        var lines: [String] = ["日期：\(date)", "距上次打开：\(gapDays) 天，连续学习：\(streak) 天"]
        for m in modules {
            lines.append("\(m.name)：共 \(m.total) 条，已学 \(m.studied)，固化 \(m.graduated)，到期 \(m.due)，今日新卡 \(m.newToday)")
        }
        lines.append("四模块合计到期 \(totalDue) 条，已固化 \(totalGraduated) 条")
        lines.append("本地按艾宾浩斯排出的方案：\(headline)")
        return lines.joined(separator: "\n")
    }

    static func load(now: Date = Date()) -> GlobalCoachSnapshot {
        let day = StudyEngine.dayString(now)
        let frenchMemory = decode([String: MemoryRecord].self, key: "french_memory_v2") ?? [:]
        let scienceMemory = decode([String: MemoryRecord].self, key: "science_memory_v1") ?? [:]
        let frenchPlan = decode(StudyPlan.self, key: "french_study_plan_v1")
        let sciencePlan = decode(SciencePlan.self, key: "science_plan_v1")
        let bank = WordBank.shared
        let sci = ScienceBank.shared

        func tally(_ ids: [String], _ memory: [String: MemoryRecord]) -> (studied: Int, graduated: Int, due: Int) {
            let nowTS = now.timeIntervalSince1970
            var studied = 0, graduated = 0, due = 0
            for id in ids {
                guard let rec = memory[id] else { continue }
                studied += 1
                if rec.isGraduated { graduated += 1 }
                else if rec.dueAt <= nowTS { due += 1 }
            }
            return (studied, graduated, due)
        }

        var modules: [CoachModuleStat] = []
        let activeSource = WordSource(rawValue: UserDefaults.standard.string(forKey: "french_source_v1") ?? "") ?? .enavant
        for src in WordSource.allCases {
            let ids = bank.words(for: src).map(\.id)
            let t = tally(ids, frenchMemory)
            modules.append(CoachModuleStat(name: src.label,
                                           total: ids.count, studied: t.studied,
                                           graduated: t.graduated, due: t.due,
                                           newToday: src == activeSource ? (frenchPlan?.queue.count ?? 0) : 0))
        }
        for subject in [ScienceStore.Subject.bio, .chem] {
            let points = sci.points(for: subject)
            let formulas = sci.formulas(for: subject)
            let ids = points.map(\.id) + formulas.map { "f" + $0.id }
            let t = tally(ids, scienceMemory)
            modules.append(CoachModuleStat(name: subject.label,
                                           total: ids.count, studied: t.studied,
                                           graduated: t.graduated, due: t.due,
                                           newToday: sciencePlan?.newQueues[subject.rawValue]?.ids.count ?? 0))
        }

        let gap = max(StudyEngine.openState(plan: frenchPlan ?? .initial(today: day), now: now).gap,
                      sciencePlan.map { StudyEngine.daysBetween($0.lastOpenDate, day) } ?? 0)
        let due = modules.reduce(0) { $0 + $1.due }
        let headline = gap >= SmartPlanner.gapStopNewDays
            ? "断更 \(gap) 天：新卡全停，先清到期旧账"
            : due > SmartPlanner.reviewCapBase
                ? "到期 \(due) 条超过上限，按超期顺序分批清"
                : "到期 \(due) 条按艾宾浩斯正常排，配当日新卡"

        return GlobalCoachSnapshot(date: day, modules: modules, gapDays: gap,
                                   streak: frenchPlan?.streak ?? sciencePlan?.streak ?? 1,
                                   headline: headline)
    }

    private static func decode<T: Codable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

/// 当天已写入的方案，跨模块共用；每日只生成一次。
struct DailyCoachRecord: Codable {
    var date: String
    var headline: String
    var detail: String
    var moduleCount: Int
}

enum CoachPrompt {
    static let system = """
    你是「BELLA 助手」的背诵教练，服务对象是一名初二学生，同时学法语（En Avant / 简明法语）、生物、化学四个模块。
    每次收到的是四个模块的体检数据，以及本地按艾宾浩斯曲线排好的今日方案。
    你的任务：复核这个方案是否合理，用 3~4 句中文说明今天四个模块各该怎么排、先背哪个、怎么防止再断更。
    要求：具体可执行（说清先背哪个模块、每背完一组做什么），不要空话套话，不要重复数据原话，
    不要输出标题、列表符号、markdown 或 JSON，只输出一段正文，总字数不超过 160 字。
    """
}

enum CoachService {
    /// OpenAI 兼容 /chat/completions。base_url / model / key 在「今日方案」页的设置里填。
    /// v2 键：v0.5 存过的旧 base/model 会把 hy4-flash 默认值顶掉（hy4 深度推理 → 正文为空）。
    /// 换键让旧值自然失效，不做兼容垫片；token 与端点无关，沿用原键。
    private enum Key {
        static let base = "coach_base_url_v2"
        static let model = "coach_model_v2"
        static let token = "coach_api_key"
    }

    /// 腾讯云大模型服务平台 TokenHub（OpenAI 兼容）。与 Valen-Learn 同一端点：
    /// https://tokenhub.tencentmaas.com/v1 —— 老的 api.hunyuan.cloud.tencent.com 只认旧 Key。
    static let defaultBase = "https://tokenhub.tencentmaas.com/v1"
    /// hy4 / hy3 推理更重；flash 更快也更省。两者都已在请求里显式关闭 thinking，
    /// 详见 Body.thinking 的注释。默认值保持 flash，用户也可在设置里切 hy4。
    static let defaultModel = "hy4-flash"
    /// 装机脚本从本机 gitignore 的 Key 文件注入到 Info.plist，公开仓库/CI 里没有 Key。
    private static let bundleToken = Bundle.main.object(forInfoDictionaryKey: "CoachAPIKey") as? String

    static var baseURL: String {
        get { UserDefaults.standard.string(forKey: Key.base) ?? defaultBase }
        set { UserDefaults.standard.set(newValue, forKey: Key.base) }
    }

    static var model: String {
        get { UserDefaults.standard.string(forKey: Key.model) ?? defaultModel }
        set { UserDefaults.standard.set(newValue, forKey: Key.model) }
    }

    static var token: String {
        get {
            if let saved = UserDefaults.standard.string(forKey: Key.token), !saved.isEmpty {
                return saved
            }
            return bundleToken?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        }
        set { UserDefaults.standard.set(newValue, forKey: Key.token) }
    }

    static var isConfigured: Bool { !model.isEmpty && !token.isEmpty }

    enum CoachError: LocalizedError {
        case notConfigured
        case badURL
        case http(Int, String)
        case empty

        var errorDescription: String? {
            switch self {
            case .notConfigured: return "还没填 Hy4 的模型名与 Key"
            case .badURL: return "Base URL 格式不对"
            case .http(let code, let body): return "接口返回 \(code)：\(body.prefix(120))"
            case .empty: return "模型 \(model) 没返回正文，请点「重新分析」重试"
            }
        }
    }

    private struct Message: Codable { let role: String; let content: String }
    private struct Thinking: Codable { let type: String }
    private struct Body: Codable {
        let model: String
        let messages: [Message]
        let temperature: Double
        let max_tokens: Int
        /// TokenHub 的 hy4 / hy4-flash 默认开推理。四模块 prompt 会让 reasoning 吃掉
        /// 1200~2800 token，max_tokens 用尽后 content 直接为空（finish_reason=length）。
        /// 这里显式关掉 thinking：实测 hy4 / hy4-flash 均返回 reasoning=0、正文正常。
        let thinking: Thinking
    }
    private struct Reply: Codable {
        struct Choice: Codable {
            struct Msg: Codable { let content: String? }
            let message: Msg
        }
        let choices: [Choice]?
    }

    /// 30 秒拿不到就放弃，别把复盘页卡死（UI 有本地方案兜底）
    static func ask(_ user: String) async throws -> String {
        guard isConfigured else { throw CoachError.notConfigured }
        guard let url = URL(string: baseURL.hasSuffix("/")
                             ? baseURL + "chat/completions"
                             : baseURL + "/chat/completions") else { throw CoachError.badURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let body = Body(model: model,
                        messages: [Message(role: "system", content: CoachPrompt.system),
                                   Message(role: "user", content: user)],
                        temperature: 0.4,
                        max_tokens: 1200,
                        thinking: Thinking(type: "disabled"))
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw CoachError.http(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data),
              let text = reply.choices?.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { throw CoachError.empty }
        return text
    }
}
