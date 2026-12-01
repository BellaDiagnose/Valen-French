import Foundation

/// core/planner.js 的 Swift 版：每日四模块计划、完成推进、备份与校验。
enum Planner {
    struct TaskSeed {
        var key: String
        var title: String
        var activity: Activity
        var module: LearningModule
        var itemIds: [String]
        var reason: String
        var weight: Int
    }

    static let ids = Catalog.order

    // MARK: 档案

    static func hydrate(_ profile: inout Profile, name: String) {
        let defaults = Settings()
        profile.learnerId = name
        if profile.recordVersion == 0 { profile.recordVersion = profile.events.count }

        var settings = profile.settings
        if settings.base.isEmpty { settings.base = defaults.base }
        if settings.model.isEmpty { settings.model = defaults.model }
        if !ids.contains(where: { settings.enabledModules.contains($0) }) {
            settings.enabledModules = ids
        } else {
            settings.enabledModules = settings.enabledModules.filter { ids.contains($0) }
        }
        if settings.dailyMinutes < 10 { settings.dailyMinutes = name == "Valen" ? 20 : 30 }
        if settings.targetStage.isEmpty { settings.targetStage = name == "Valen" ? "Primary" : "Junior Cycle" }
        profile.settings = settings
    }

    static func all(_ modules: [String: LearningModule]) -> [Item] {
        ids.flatMap { (modules[$0]?.all ?? []) }
    }

    static func itemModule(_ item: Item, _ modules: [String: LearningModule]) -> String? {
        ids.first { id in (modules[id]?.all ?? []).contains { $0.id == item.id } }
    }

    static func count(_ task: TaskPlan) -> Int {
        Set(task.evidence.map { $0.itemId }).count
    }

    // MARK: 校验

    static func validate(_ tasks: [TaskPlan], _ profile: Profile,
                         _ modules: [String: LearningModule], budget: Int) -> Validation {
        var keys = Set<String>()
        var items: [String: Item] = [:]
        for item in all(modules) { items[item.id] = item }
        var used = 0

        for task in tasks {
            if task.id.isEmpty || keys.contains(task.id) { return Validation(ok: false, error: "任务标识重复", totalMinutes: nil) }
            keys.insert(task.id)
            if task.minutes < 0 { return Validation(ok: false, error: "任务时间无效", totalMinutes: nil) }
            if task.itemIds.isEmpty || Set(task.itemIds).count != task.itemIds.count {
                return Validation(ok: false, error: "任务内容为空或重复", totalMinutes: nil)
            }
            if task.itemIds.contains(where: { items[$0] == nil }) {
                return Validation(ok: false, error: "存在未知知识点", totalMinutes: nil)
            }
            if !profile.settings.enabledModules.contains(task.moduleId) {
                return Validation(ok: false, error: "课程未启用", totalMinutes: nil)
            }
            if task.itemIds.contains(where: { id in
                guard let item = items[id] else { return true }
                return itemModule(item, modules) != task.moduleId
            }) {
                return Validation(ok: false, error: "任务引用跨课程内容", totalMinutes: nil)
            }
            if task.target < 1 || task.target > task.itemIds.count {
                return Validation(ok: false, error: "完成条件超出内容范围", totalMinutes: nil)
            }
            used += task.minutes
        }
        return used <= budget
            ? Validation(ok: true, error: nil, totalMinutes: used)
            : Validation(ok: false, error: "计划超出时间预算", totalMinutes: nil)
    }

    // MARK: 构造

    static func construct(_ profile: inout Profile, _ modules: [String: LearningModule],
                          _ now: Double = Clock.now()) -> [TaskPlan] {
        let active = profile.settings.enabledModules.compactMap { modules[$0] }
        guard let firstActive = active.first else { return [] }

        var items: [String: Item] = [:]
        for item in all(modules) { items[item.id] = item }

        let due = active.flatMap { module in
            Engine.groups(module, profile, now).due.map { (module, $0) }
        }.sorted { left, right in
            (profile.memory[left.1.id]?.dueAt ?? 0) < (profile.memory[right.1.id]?.dueAt ?? 0)
        }
        let learned = active.flatMap { module in
            module.points.filter { profile.memory[$0.id] != nil }.map { (module, $0) }
        }

        let first: (module: LearningModule, item: Item)
        if let head = due.first { first = head }
        else if let head = learned.first { first = head }
        else if let item = firstActive.points.first { first = (firstActive, item) }
        else { return [] }

        let reviewKind = first.item.kind
        let reviewSource: [(LearningModule, Item)]
        if !due.isEmpty { reviewSource = due }
        else if !learned.isEmpty { reviewSource = learned }
        else { reviewSource = firstActive.points.map { (firstActive, $0) } }
        let reviewPool = reviewSource
            .filter { $0.0.id == first.module.id && $0.1.kind == reviewKind }
            .map { $0.1 }

        let french = active.first { $0.kind == .french } ?? firstActive
        let fresh = french.points.filter { profile.memory[$0.id] == nil }
        let gap = Int(((Clock.noon(Clock.dateKey(now)) - Clock.noon(profile.lastOpen.isEmpty ? Clock.dateKey(now) : profile.lastOpen)) / Clock.dayMilliseconds).rounded())
        let secondPool: [Item]
        if gap >= 3 {
            secondPool = Array(french.points.filter { profile.memory[$0.id] != nil }.prefix(3))
        } else if !fresh.isEmpty {
            secondPool = fresh
        } else {
            secondPool = french.points.filter { profile.memory[$0.id] != nil }
        }

        let science = active.first { $0.kind == .science } ?? firstActive
        let wrongs: [Item] = profile.events.reversed().compactMap { event in
            guard event.verdict == .wrong, let item = items[event.itemId] else { return nil }
            return item
        }.filter { item in active.contains { $0.points.contains { $0.id == item.id } } }

        let expression = wrongs.first { item in science.points.contains { $0.id == item.id } }
            ?? science.points.first { profile.memory[$0.id] != nil }
            ?? science.points.first
        let retest: Item? = wrongs.first ?? expression
        let retestModule = retest.flatMap { itemModule($0, modules) }.flatMap { modules[$0] }

        var retestPool: [Item] = []
        if let retest, let retestModule {
            retestPool = [retest]
                + retestModule.points.filter { $0.id != retest.id && profile.memory[$0.id] != nil }
                + retestModule.points.filter { $0.id != retest.id && profile.memory[$0.id] == nil }
        }

        var seeds: [TaskSeed] = []
        seeds.append(TaskSeed(
            key: "review",
            title: !due.isEmpty ? "到期与长期抽查" : (!learned.isEmpty ? "旧知识主动回忆" : "入门短诊断"),
            activity: (!due.isEmpty || !learned.isEmpty) ? .cards : .quiz,
            module: first.module,
            itemIds: reviewPool.map { $0.id },
            reason: !due.isEmpty
                ? "优先安排到期条目；长期固化内容也保留低频抽查。"
                : (learned.isEmpty ? "当前证据不足，用短测建立起点。" : "从已学内容取样，先检查能否回忆。"),
            weight: 8
        ))
        seeds.append(TaskSeed(
            key: "new",
            title: gap >= 3 ? "断更后旧知恢复" : (!fresh.isEmpty ? "新内容与例句" : "重点内容巩固"),
            activity: .cards,
            module: french,
            itemIds: (secondPool.isEmpty ? french.points : secondPool).map { $0.id },
            reason: gap >= 3 ? "已暂停新卡，先恢复旧知识。" : (fresh.isEmpty ? "没有新内容，取已学内容巩固。" : "从未学内容中固定选取一组，完成后当天不补位。"),
            weight: 8
        ))
        if let expression {
            seeds.append(TaskSeed(
                key: "expression",
                title: science.kind == .science ? "概念与英文表达" : "例句与语言表达",
                activity: .expression,
                module: science,
                itemIds: [expression.id],
                reason: "把概念回忆与语言表达分开记录；自由回答保留待评状态。",
                weight: 10
            ))
        }
        if let retestModule {
            seeds.append(TaskSeed(
                key: "retest",
                title: "独立再测",
                activity: .quiz,
                module: retestModule,
                itemIds: retestPool.map { $0.id },
                reason: !wrongs.isEmpty
                    ? "优先重新检查近期错题；提示使用单独记录。"
                    : "用独立术语或词形回忆检查记忆，不等同于理解和应用评估。",
                weight: 4
            ))
        }

        let date = Clock.dateKey(now)
        return seeds.compactMap { seed in
            var seen = Set<String>()
            let unique = seed.itemIds.filter { seen.insert($0).inserted }
            let trimmed = Array(unique.prefix(seed.activity == .expression ? 1 : 120))
            guard !trimmed.isEmpty else { return nil }
            let target = seed.activity == .expression ? 1 : min(seed.activity == .quiz ? 2 : 3, trimmed.count)
            return TaskPlan(id: date + ":" + seed.key, key: seed.key, title: seed.title,
                            activity: seed.activity, moduleId: seed.module.id,
                            itemIds: trimmed, target: target, minutes: seed.weight,
                            reason: seed.reason, evidence: [], status: .pending)
        }
    }

    // MARK: 当日方案

    @discardableResult
    static func daily(_ profile: inout Profile, _ modules: [String: LearningModule],
                      _ now: Double = Clock.now(), force: Bool = false) -> DayPlan {
        let date = Clock.dateKey(now)
        let budget = profile.settings.dailyMinutes
        let courses = profile.settings.enabledModules.joined(separator: ",")
        if let old = profile.taskPlans[date], !force, old.budget == budget, old.courses == courses {
            return old
        }

        let done = (profile.taskPlans[date]?.tasks ?? []).filter { $0.status == .completed }
        let used = done.reduce(0) { $0 + $1.minutes }
        let room = max(0, budget - used)
        var tasks = construct(&profile, modules, now).filter { task in
            !done.contains { $0.key == task.key }
        }

        if room > 0 {
            let sum = max(1, tasks.reduce(0) { $0 + $1.minutes })
            var allocated = 0
            tasks = tasks.enumerated().map { index, task in
                var task = task
                let minutes = index == tasks.count - 1
                    ? room - allocated
                    : max(1, Int(Double(task.minutes) / Double(sum) * Double(room)))
                allocated += minutes
                let existing = profile.taskPlans[date]?.tasks.first { $0.key == task.key && $0.moduleId == task.moduleId }
                let capacity = task.activity == .expression
                    ? 1
                    : max(1, min(120, Int(Double(minutes) * (task.activity == .quiz ? 1.5 : 2))))
                let doneIds = (existing?.evidence ?? []).map { $0.itemId }
                var seen = Set<String>()
                let merged = (doneIds + task.itemIds).filter { seen.insert($0).inserted }
                task.itemIds = Array(merged.prefix(max(doneIds.count, capacity)))
                task.target = task.itemIds.count
                task.minutes = minutes
                task.evidence = existing?.evidence ?? []
                task.status = existing?.status ?? .pending
                return task
            }.filter { $0.minutes > 0 }
        } else {
            tasks = []
        }

        tasks = tasks.filter { profile.settings.enabledModules.contains($0.moduleId) }
        var check = validate(tasks, profile, modules, budget: room)
        if !check.ok {
            tasks = []
            check = Validation(ok: false, error: check.error, totalMinutes: nil)
        }

        let plan = DayPlan(date: date, budget: budget, courses: courses,
                           version: (profile.taskPlans[date]?.version ?? 0) + 1,
                           recordVersion: profile.recordVersion,
                           tasks: done + tasks, revisedAt: now, validation: check)
        profile.taskPlans[date] = plan
        return plan
    }

    // MARK: 完成推进

    @discardableResult
    static func advance(_ profile: inout Profile, taskId: String, event: LearningEvent,
                        _ modules: [String: LearningModule]) -> TaskPlan? {
        var plan = daily(&profile, modules, event.time)
        guard let index = plan.tasks.firstIndex(where: { $0.id == taskId }) else { return nil }
        var task = plan.tasks[index]
        guard task.status != .completed, task.itemIds.contains(event.itemId) else { return task }

        if task.activity == .expression && event.method != "free-explanation" { return task }
        if task.activity == .quiz && event.origin != "quiz" { return task }
        if task.activity == .cards && event.origin != "card" { return task }
        if task.evidence.contains(where: { $0.eventId == event.eventId }) { return task }

        task.evidence.append(Evidence(eventId: event.eventId, itemId: event.itemId,
                                      verdict: event.verdict, hintUsed: event.hintUsed))
        task.status = count(task) >= task.target ? .completed : .active
        plan.tasks[index] = task
        plan.recordVersion = profile.recordVersion
        profile.taskPlans[plan.date] = plan
        return task
    }

    // MARK: 备份

    struct Archive: Codable {
        var format: String
        var version: Int
        var learner: String
        var exportedAt: String
        var profile: Profile
    }

    static func archive(_ profile: Profile, _ name: String) -> Archive {
        let formatter = ISO8601DateFormatter()
        return Archive(format: "bella-valen-learning-archive", version: 1,
                       learner: name, exportedAt: formatter.string(from: Date()), profile: profile)
    }

    enum ArchiveError: Error, LocalizedError {
        case invalid(String)

        var errorDescription: String? {
            switch self {
            case .invalid(let message): return message
            }
        }
    }

    static func validateArchive(_ data: Data, _ modules: [String: LearningModule]) throws -> (learner: String, profile: Profile) {
        let archive: Archive
        do {
            archive = try JSONDecoder().decode(Archive.self, from: data)
        } catch {
            throw ArchiveError.invalid("备份结构不完整")
        }
        guard archive.format == "bella-valen-learning-archive", archive.version == 1,
              ["Bella", "Valen"].contains(archive.learner) else {
            throw ArchiveError.invalid("不是受支持的学习记录备份")
        }
        let profile = archive.profile
        guard profile.events.count <= 5000 else {
            throw ArchiveError.invalid("记录数量超出原型恢复限制")
        }
        let valid = Set(all(modules).map { $0.id })
        for (id, record) in profile.memory {
            guard valid.contains(id), (0 ... 7).contains(record.stage),
                  record.lastReview.isFinite, record.dueAt.isFinite else {
                throw ArchiveError.invalid("包含无效知识点或记忆记录")
            }
        }
        for event in profile.events {
            guard valid.contains(event.itemId), event.time.isFinite else {
                throw ArchiveError.invalid("包含无效作答事件")
            }
        }
        guard (10 ... 120).contains(profile.settings.dailyMinutes) else {
            throw ArchiveError.invalid("时间预算超出允许范围")
        }
        var restored = profile
        hydrate(&restored, name: archive.learner)
        return (archive.learner, restored)
    }
}
