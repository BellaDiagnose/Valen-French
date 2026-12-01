import Foundation

// MARK: - 记忆与事件

struct MemoryRecord: Codable, Hashable {
    var stage: Int
    var lastReview: Double
    var dueAt: Double
}

enum Bucket: String, CaseIterable {
    case due, learning, fresh, graduated

    var label: String {
        switch self {
        case .due: return "今日待复习"
        case .learning: return "学习中"
        case .fresh: return "新卡片"
        case .graduated: return "已固化"
        }
    }
}

enum Verdict: String, Codable {
    case right, near, wrong, pending, skipped

    var label: String {
        switch self {
        case .right: return "答对了 ✓"
        case .near: return "差一点 · 计正确，请重写正确形式"
        case .wrong: return "还没记住 · 正确答案如下"
        case .pending: return "手写已保存，待核对"
        case .skipped: return "未作答"
        }
    }
}

enum Assessment: String, Codable {
    case selfRated = "self"
    case objective
    case pending
}

struct LearningEvent: Codable, Identifiable {
    var eventId: String
    var itemId: String
    var time: Double
    var verdict: Verdict
    var assessment: Assessment
    var method: String
    var dimension: String
    var origin: String
    var hintUsed: Bool
    var elapsedSeconds: Double
    var answer: String?
    var learnerId: String?
    var contentVersion: String

    var id: String { eventId }
}

struct MasterySlot: Codable, Hashable {
    var attempts: Int = 0
    var independent: Int = 0
    var right: Int = 0
    var selfRated: Int = 0
    var pending: Int = 0
    var lastTime: Double = 0
}

// MARK: - 设置

struct Settings: Codable, Hashable {
    var base: String = "https://tokenhub.tencentmaas.com/v1"
    var model: String = "hy4-flash"
    var speech: String = "auto"
    var accent: String = "en-IE"
    var speed: String = "normal"
    var dailyMinutes: Int = 30
    var enabledModules: [String] = Catalog.order
    var targetStage: String = "Junior Cycle"
    var provider: String = "hy4"
    var timeout: Int = 30
    var structuredOutput: Bool = true
}

// MARK: - 计划

enum Activity: String, Codable {
    case cards, quiz, expression
}

enum TaskStatus: String, Codable {
    case pending, active, completed
}

struct Evidence: Codable, Hashable {
    var eventId: String
    var itemId: String
    var verdict: Verdict
    var hintUsed: Bool
}

struct TaskPlan: Codable, Identifiable {
    var id: String
    var key: String
    var title: String
    var activity: Activity
    var moduleId: String
    var itemIds: [String]
    var target: Int
    var minutes: Int
    var reason: String
    var evidence: [Evidence]
    var status: TaskStatus
}

struct Validation: Codable, Hashable {
    var ok: Bool
    var error: String?
    var totalMinutes: Int?
}

struct DayPlan: Codable {
    var date: String
    var budget: Int
    var courses: String
    var version: Int
    var recordVersion: Int
    var tasks: [TaskPlan]
    var revisedAt: Double
    var validation: Validation?
}

/// 每门课当天抽出的卡组（core/engine.js ensurePlan 的返回）
struct ModulePlan: Codable, Hashable {
    var date: String
    var quota: Int
    var cap: Int
    var gap: Int
    var review: [String]
    var fresh: [String]
    var queue: [String]
    var backlog: Int
}

struct QuizStat: Codable, Hashable {
    var total: Int = 0
    var right: Int = 0
}

// MARK: - 学习档案

struct Profile: Codable {
    var learnerId: String = ""
    var memory: [String: MemoryRecord] = [:]
    var verbMemory: [String: MemoryRecord] = [:]
    var plans: [String: ModulePlan] = [:]
    var quizzes: [String: QuizStat] = [:]
    var lastOpen: String = Clock.dateKey()
    var streak: Int = 0
    var days: [String] = []
    var events: [LearningEvent] = []
    var mastery: [String: [String: MasterySlot]] = [:]
    var taskPlans: [String: DayPlan] = [:]
    var recordVersion: Int = 0
    var settings: Settings = Settings()

    init() {}

    // 存档来自旧版本时缺字段不算异常：集合类字段缺省为空，设置项逐项兜底。
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        learnerId = (try? container.decode(String.self, forKey: .learnerId)) ?? ""
        memory = (try? container.decode([String: MemoryRecord].self, forKey: .memory)) ?? [:]
        verbMemory = (try? container.decode([String: MemoryRecord].self, forKey: .verbMemory)) ?? [:]
        plans = (try? container.decode([String: ModulePlan].self, forKey: .plans)) ?? [:]
        quizzes = (try? container.decode([String: QuizStat].self, forKey: .quizzes)) ?? [:]
        lastOpen = (try? container.decode(String.self, forKey: .lastOpen)) ?? Clock.dateKey()
        streak = (try? container.decode(Int.self, forKey: .streak)) ?? 0
        days = (try? container.decode([String].self, forKey: .days)) ?? []
        events = (try? container.decode([LearningEvent].self, forKey: .events)) ?? []
        mastery = (try? container.decode([String: [String: MasterySlot]].self, forKey: .mastery)) ?? [:]
        taskPlans = (try? container.decode([String: DayPlan].self, forKey: .taskPlans)) ?? [:]
        recordVersion = (try? container.decode(Int.self, forKey: .recordVersion)) ?? events.count
        settings = (try? container.decode(Settings.self, forKey: .settings)) ?? Settings()
    }
}

// MARK: - 存储的整体状态

struct LearningDatabase: Codable {
    var version: Int = 3
    var student: String = "Bella"
    var profiles: [String: Profile] = ["Bella": Profile(), "Valen": Profile()]
    var migratedLegacy: Bool = false

    /// 新建档案：Valen 默认 20 分钟 / 小学学段，与小程序 create() 的初始值一致。
    static func fresh() -> LearningDatabase {
        var valen = Profile()
        valen.settings.dailyMinutes = 20
        valen.settings.targetStage = "Primary"
        return LearningDatabase(version: 3, student: "Bella",
                                profiles: ["Bella": Profile(), "Valen": valen],
                                migratedLegacy: false)
    }
}

// MARK: - 时间

enum Clock {
    static let dayMilliseconds: Double = 86_400_000

    static func now() -> Double { Date().timeIntervalSince1970 * 1000 }

    static func dateKey(_ milliseconds: Double = now()) -> String {
        let date = Date(timeIntervalSince1970: milliseconds / 1000)
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 1970
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// 当日 12:00 的毫秒时间戳，用于两日间隔运算（避免 DST 造成的 23/25 小时）
    static func noon(_ key: String) -> Double {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return 0 }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        components.hour = 12
        guard let date = Calendar.current.date(from: components) else { return 0 }
        return date.timeIntervalSince1970 * 1000
    }
}
