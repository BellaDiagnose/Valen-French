import Foundation

enum Way: String {
    case choice, recall
}

enum QuizKind: String {
    case point, formula
}

struct Choice: Identifiable, Hashable {
    let id: String
    let label: String
}

struct QuizQuestion {
    var item: Item
    var prompt: String
    var answer: String
    var choices: [Choice]
    var kind: String
    var answered: Bool = false
    var selected: String?
    var verdict: Verdict?
    var version: Int = 0
}

struct Buckets {
    var due: [Item] = []
    var learning: [Item] = []
    var fresh: [Item] = []
    var graduated: [Item] = []

    subscript(bucket: Bucket) -> [Item] {
        get {
            switch bucket {
            case .due: return due
            case .learning: return learning
            case .fresh: return fresh
            case .graduated: return graduated
            }
        }
        set {
            switch bucket {
            case .due: due = newValue
            case .learning: learning = newValue
            case .fresh: fresh = newValue
            case .graduated: graduated = newValue
            }
        }
    }
}

struct ModuleStats {
    var buckets: Buckets
    var total: Int
    var studied: Int
    var due: Int
    var graduated: Int
}

/// core/engine.js 的 Swift 版：记忆阶段、卡组、判分后的记录与事件。
/// 全部是纯函数（除显式接收 inout Profile），便于在 macOS 上直接跑等价测试。
enum Engine {
    static let days = [1, 2, 4, 7, 15, 30, 60]

    // MARK: 分桶

    static func bucket(_ item: Item, _ profile: Profile, _ now: Double) -> Bucket {
        guard let record = profile.memory[item.id] else { return .fresh }
        if record.stage >= 7 {
            return now - record.lastReview >= 90 * Clock.dayMilliseconds ? .due : .graduated
        }
        return record.dueAt <= now ? .due : .learning
    }

    static func groups(_ module: LearningModule, _ profile: Profile, _ now: Double = Clock.now()) -> Buckets {
        var buckets = Buckets()
        for item in module.all { buckets[bucket(item, profile, now)].append(item) }
        buckets.due.sort { (profile.memory[$0.id]?.dueAt ?? 0) < (profile.memory[$1.id]?.dueAt ?? 0) }
        return buckets
    }

    // MARK: 当日卡组

    @discardableResult
    static func ensurePlan(_ module: LearningModule, _ profile: inout Profile, _ now: Double = Clock.now()) -> ModulePlan {
        let day = Clock.dateKey(now)
        if let plan = profile.plans[module.id], plan.date == day { return plan }

        var quota = 20
        if let quiz = profile.quizzes[module.id], quiz.total > 0 {
            let accuracy = Double(quiz.right) / Double(quiz.total)
            quota = accuracy >= 0.85 ? 25 : (accuracy < 0.6 ? 15 : 20)
        }
        let gap = Int(((Clock.noon(day) - Clock.noon(profile.lastOpen.isEmpty ? day : profile.lastOpen)) / Clock.dayMilliseconds).rounded())
        if gap >= 3 { quota = 0 }

        let due = module.points
            .filter { bucket($0, profile, now) == .due }
            .sorted { (profile.memory[$0.id]?.dueAt ?? 0) < (profile.memory[$1.id]?.dueAt ?? 0) }
        var cap = gap >= 3 ? 30 : 40
        if let quiz = profile.quizzes[module.id], quiz.total > 0 {
            let accuracy = Double(quiz.right) / Double(quiz.total)
            cap += accuracy >= 0.85 ? 10 : (accuracy < 0.6 ? -10 : 0)
        }
        cap = max(20, min(80, cap))
        if due.count > cap { quota = min(quota, 5) }

        let review = due.prefix(cap).map { $0.id }
        let fresh = module.points.filter { profile.memory[$0.id] == nil }.prefix(quota).map { $0.id }
        let plan = ModulePlan(date: day, quota: quota, cap: cap, gap: gap,
                              review: review, fresh: fresh,
                              queue: review + fresh, backlog: due.count)
        profile.plans[module.id] = plan
        return plan
    }

    static func remaining(_ module: LearningModule, _ profile: inout Profile, _ now: Double = Clock.now()) -> [Item] {
        let plan = ensurePlan(module, &profile, now)
        let today = Clock.dateKey(now)
        return plan.queue
            .compactMap { id in module.all.first { $0.id == id } }
            .filter { Clock.dateKey(profile.memory[$0.id]?.lastReview ?? 0) != today }
    }

    // MARK: 作答

    @discardableResult
    static func rate(_ profile: inout Profile, _ item: Item, remember: Bool,
                     _ now: Double = Clock.now(), origin: String = "card",
                     verdict: Verdict? = nil, method: String? = nil,
                     assessment: Assessment? = nil, dimension: String = "memory",
                     answer: String? = nil) -> MemoryRecord {
        let old = profile.memory[item.id]
        let sameDay = old.map { Clock.dateKey($0.lastReview) == Clock.dateKey(now) } ?? false
        let stage: Int
        if remember {
            stage = min(7, sameDay ? (old?.stage ?? 0) : ((old?.stage ?? -1) + 1))
        } else {
            stage = 0
        }
        let interval = stage >= 7 ? 90 : days[stage]
        let record = MemoryRecord(stage: stage,
                                  lastReview: now,
                                  dueAt: now + Double(interval) * Clock.dayMilliseconds)
        profile.memory[item.id] = record

        let today = Clock.dateKey(now)
        if !profile.days.contains(today) { profile.days.append(today) }
        let dates = Set(profile.days)
        var streak = 0
        var cursor = now
        while dates.contains(Clock.dateKey(cursor)) {
            streak += 1
            cursor -= Clock.dayMilliseconds
        }
        profile.streak = streak

        log(&profile, item, now: now, event: EventInput(
            origin: origin,
            verdict: verdict ?? (remember ? .right : .wrong),
            assessment: assessment ?? (origin == "card" ? .selfRated : .objective),
            method: method ?? (origin == "card" ? "self-rating" : "recognition"),
            dimension: dimension,
            answer: answer
        ))
        return record
    }

    struct EventInput {
        var origin: String
        var verdict: Verdict
        var assessment: Assessment
        var method: String
        var dimension: String = "memory"
        var hintUsed: Bool = false
        var answer: String?
        var elapsedSeconds: Double = 0
    }

    @discardableResult
    static func log(_ profile: inout Profile, _ item: Item, now: Double = Clock.now(), event input: EventInput) -> LearningEvent {
        let event = LearningEvent(
            eventId: String(Int(now), radix: 36) + "-" + String(UInt64.random(in: 0 ..< 7_000_000_000), radix: 36),
            itemId: item.id,
            time: now,
            verdict: input.verdict,
            assessment: input.assessment,
            method: input.method,
            dimension: input.dimension,
            origin: input.origin,
            hintUsed: input.hintUsed,
            elapsedSeconds: input.elapsedSeconds,
            answer: input.answer,
            learnerId: profile.learnerId,
            contentVersion: "b479709"
        )
        profile.events.append(event)
        profile.recordVersion += 1

        var byDimension = profile.mastery[item.id] ?? [:]
        var slot = byDimension[input.dimension] ?? MasterySlot()
        slot.attempts += 1
        switch input.assessment {
        case .selfRated:
            slot.selfRated += 1
        case .pending:
            slot.pending += 1
        case .objective:
            if !input.hintUsed && input.method != "recognition" { slot.independent += 1 }
            if input.verdict == .right || input.verdict == .near { slot.right += 1 }
        }
        slot.lastTime = now
        byDimension[input.dimension] = slot
        profile.mastery[item.id] = byDimension
        return event
    }

    // MARK: 展示与统计

    static func stageLabel(_ record: MemoryRecord?) -> String {
        guard let record else { return "新卡 · 未开始" }
        if record.stage >= 7 { return "已固化 · 90天抽查" }
        return "第 \(record.stage + 1) 档 · \(days[record.stage]) 天间隔"
    }

    static func todayDone(_ module: LearningModule, _ profile: Profile, _ now: Double = Clock.now()) -> Int {
        let today = Clock.dateKey(now)
        return module.points.filter { item in
            guard let record = profile.memory[item.id] else { return false }
            return Clock.dateKey(record.lastReview) == today
        }.count
    }

    static func stats(_ module: LearningModule, _ profile: Profile, _ now: Double = Clock.now()) -> ModuleStats {
        let buckets = groups(module, profile, now)
        return ModuleStats(buckets: buckets,
                           total: module.all.count,
                           studied: buckets.due.count + buckets.learning.count + buckets.graduated.count,
                           due: buckets.due.count,
                           graduated: buckets.graduated.count)
    }

    static func shuffle<T>(_ list: [T], _ rng: inout some RandomNumberGenerator) -> [T] {
        var array = list
        guard array.count > 1 else { return array }
        for index in stride(from: array.count - 1, to: 0, by: -1) {
            let pick = Int(rng.next() % UInt64(index + 1))
            array.swapAt(index, pick)
        }
        return array
    }

    // MARK: 出题

    static func question(module: LearningModule, way: Way, kind: QuizKind,
                         seen: [String] = [], candidateIds: [String]? = nil,
                         rng: inout some RandomNumberGenerator) -> QuizQuestion? {
        var pool = kind == .formula ? module.formulas : module.points
        if way == .recall && kind == .formula {
            pool = pool.filter { Recall.isDictatableFormula($0.formula ?? "") }
        }
        guard !pool.isEmpty else { return nil }

        let candidates: [Item]
        if let candidateIds, !candidateIds.isEmpty {
            candidates = pool.filter { candidateIds.contains($0.id) }
        } else {
            candidates = pool
        }
        var available = candidates.filter { !seen.contains($0.id) }
        if available.isEmpty { available = candidates }
        guard !available.isEmpty else { return nil }

        let item = available[Int(rng.next() % UInt64(available.count))]
        let recall = way == .recall
        let enFirst = true
        let french = module.kind == .french

        func text(_ item: Item) -> String {
            if item.kind == .formula { return enFirst ? item.cn : (item.formula ?? "") }
            if french { return enFirst ? item.cn : (item.fr ?? "") }
            return enFirst ? item.cn : (item.en ?? "")
        }

        let answer: String
        let prompt: String
        if recall {
            answer = item.fr ?? item.formula ?? item.en ?? item.cn
            prompt = item.cn
        } else if item.kind == .formula {
            answer = enFirst ? item.cn : (item.formula ?? "")
            prompt = enFirst ? (item.formula ?? "") : item.cn
        } else if french {
            answer = enFirst ? item.cn : (item.fr ?? "")
            prompt = enFirst ? (item.fr ?? "") : item.cn
        } else {
            answer = enFirst ? item.cn : (item.en ?? "")
            prompt = enFirst ? (item.en ?? "") : item.cn
        }

        let distractors = shuffle(pool.filter { $0.id != item.id && text($0) != answer }, &rng)
        var choices: [Choice] = []
        var used: Set<String> = [answer]
        for candidate in distractors {
            let label = text(candidate)
            if !used.contains(label) {
                choices.append(Choice(id: candidate.id, label: label))
                used.insert(label)
            }
            if choices.count == 3 { break }
        }
        choices.append(Choice(id: item.id, label: answer))

        return QuizQuestion(item: item,
                            prompt: prompt,
                            answer: answer,
                            choices: shuffle(choices, &rng),
                            kind: item.kind == .formula ? "chem" : (french ? "word" : "term"))
    }
}
