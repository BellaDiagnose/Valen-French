import Foundation

/// 学习记录页用的统计：实测记忆曲线、阶段分布、最近作答。
/// 与 core/app.js 的 analytics() 同一口径：只统计无提示的客观作答，待核对不计入曲线。
struct Analytics {
    struct CurveBin: Identifiable {
        let label: String
        var total: Int = 0
        var right: Int = 0
        var id: String { label }
        var percentage: Int? { total == 0 ? nil : Int((Double(right) / Double(total) * 100).rounded()) }
    }

    struct StageBin: Identifiable {
        let label: String
        var count: Int
        var width: Double
        var id: String { label }
    }

    struct RecentRow: Identifiable {
        let id: String
        let label: String
        let result: String
        let method: String
    }

    var curve: [CurveBin]
    var stages: [StageBin]
    var pending: Int
    var due: Int
    var recent: [RecentRow]

    static func build(_ profile: Profile, _ modules: [String: LearningModule], catalog: Catalog) -> Analytics {
        let events = Array(profile.events.suffix(500))

        var stages = (0 ..< 8).map { index in
            StageBin(label: index == 7 ? "长期" : "\(index + 1)档", count: 0, width: 0)
        }
        for record in profile.memory.values where (0 ..< 8).contains(record.stage) {
            stages[record.stage].count += 1
        }
        let peak = max(1, stages.map { $0.count }.max() ?? 0)
        stages = stages.map { bin in
            StageBin(label: bin.label, count: bin.count, width: Double(bin.count) / Double(peak) * 100)
        }

        var curve = ["<1天", "1–2天", "2–4天", "4–8天", "8–31天", "31天+"].map { CurveBin(label: $0) }
        var previous: [String: Double] = [:]
        for event in events {
            if let last = previous[event.itemId],
               event.assessment == .objective, !event.hintUsed,
               ["recall", "dictation"].contains(event.method) {
                let gap = (event.time - last) / Clock.dayMilliseconds
                let index = gap < 1 ? 0 : (gap < 2 ? 1 : (gap < 4 ? 2 : (gap < 8 ? 3 : (gap < 31 ? 4 : 5))))
                curve[index].total += 1
                if event.verdict == .right { curve[index].right += 1 }
            }
            if event.assessment == .selfRated || event.assessment == .objective {
                previous[event.itemId] = event.time
            }
        }

        let due = Catalog.order.reduce(0) { total, id in
            guard let module = modules[id] else { return total }
            return total + Engine.groups(module, profile).due.count
        }

        let recent = events.suffix(30).reversed().map { event -> RecentRow in
            let label = catalog.item(event.itemId)?.cn ?? event.itemId
            let result: String
            switch event.verdict {
            case .right: result = "正确"
            case .near: result = "近似正确"
            case .wrong: result = "错误"
            case .pending: result = "待核对"
            case .skipped: result = "自评"
            }
            return RecentRow(id: event.eventId, label: label, result: result, method: event.method)
        }

        return Analytics(curve: curve, stages: stages,
                         pending: events.filter { $0.assessment == .pending }.count,
                         due: due, recent: Array(recent))
    }
}
