import Foundation

// Swift 内核的等价测试：在 macOS 上用 swiftc 直接编译运行，不依赖 XCTest。
// 运行：./tools/test-core.sh

var failures = 0
var checks = 0

func check(_ condition: Bool, _ name: String) {
    checks += 1
    if condition {
        print("  ✓ \(name)")
    } else {
        failures += 1
        print("  ✗ \(name)")
    }
}

func checkEqual<T: Equatable>(_ left: T, _ right: T, _ name: String) {
    checks += 1
    if left == right {
        print("  ✓ \(name)")
    } else {
        failures += 1
        print("  ✗ \(name) — 期望 \(right)，实际 \(left)")
    }
}

struct LCG: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let dataURL = root.appendingPathComponent("ios/ValenFrench/Resources/Data.json")
guard let data = try? Data(contentsOf: dataURL) else {
    print("找不到 Data.json，请在仓库根目录运行")
    exit(1)
}
let catalog: Catalog
do {
    catalog = try Catalog.build(data: data)
} catch {
    print("Data.json 解码失败：\(error)")
    exit(1)
}
let modules = catalog.modules

// 1. 题库与空档案
print("题库与空档案")
let totals = Catalog.order.compactMap { modules[$0]?.all.count }
checkEqual(totals, [613, 1141, 76, 56], "四模块条目数")
checkEqual(catalog.verbs.count, 39, "动词表 39 个")
checkEqual(catalog.tenseNames.count, 5, "五个时态")
checkEqual(catalog.grammarSimple.count, 30, "简明法语 30 课语法")
var database = LearningDatabase.fresh()
var profile = database.profiles["Bella"]!
Planner.hydrate(&profile, name: "Bella")
checkEqual(profile.learnerId, "Bella", "hydrate 写入 learnerId")
checkEqual(profile.settings.dailyMinutes, 30, "Bella 默认 30 分钟")
var valen = database.profiles["Valen"]!
Planner.hydrate(&valen, name: "Valen")
checkEqual(valen.settings.dailyMinutes, 20, "Valen 默认 20 分钟")
checkEqual(valen.settings.targetStage, "Primary", "Valen 目标学段")
check(modules["enavant"]!.points.allSatisfy { $0.id.hasPrefix("e") }, "法语词 id 带 e 前缀")
check(modules["bio"]!.formulas.allSatisfy { $0.id.hasPrefix("bio:formula:") }, "公式 id 归属课程")

// 2. 记忆推进
print("记忆推进")
let word = modules["bio"]!.points[0]
let now: Double = 1_790_000_000_000
Engine.rate(&profile, word, remember: true, now)
Engine.rate(&profile, word, remember: true, now)
checkEqual(profile.memory[word.id]?.stage, 0, "同一天连续答对不跳档")
profile.memory[word.id] = MemoryRecord(stage: 4, lastReview: now, dueAt: now)
Engine.rate(&profile, word, remember: false, now)
checkEqual(profile.memory[word.id]?.stage, 0, "忘记直接归零")
profile.memory[word.id] = MemoryRecord(stage: 7, lastReview: now - 91 * Clock.dayMilliseconds, dueAt: 0)
checkEqual(Engine.bucket(word, profile, now), .due, "固化 91 天后重新到期")
checkEqual(Engine.stageLabel(profile.memory[word.id]), "已固化 · 90天抽查", "阶段文案")

// 3. 每日计划的预算与已完成任务
print("每日计划的预算与已完成任务")
var plannerProfile = Profile()
Planner.hydrate(&plannerProfile, name: "Bella")
plannerProfile.settings.dailyMinutes = 10
let small = Planner.daily(&plannerProfile, modules, now, force: true)
let smallTargets = small.tasks.reduce(0) { $0 + $1.target }
plannerProfile.settings.dailyMinutes = 60
let large = Planner.daily(&plannerProfile, modules, now, force: true)
let largeTargets = large.tasks.reduce(0) { $0 + $1.target }
check(largeTargets > smallTargets, "预算变大后任务承载量上升（\(smallTargets) → \(largeTargets)）")
check(large.validation?.ok == true, "计划通过校验")
var tasks = large.tasks
tasks[0].status = .completed
plannerProfile.taskPlans[Clock.dateKey(now)] = DayPlan(date: Clock.dateKey(now), budget: 60,
                                                     courses: plannerProfile.settings.enabledModules.joined(separator: ","),
                                                     version: 1, recordVersion: plannerProfile.recordVersion,
                                                     tasks: tasks, revisedAt: now, validation: large.validation)
plannerProfile.settings.dailyMinutes = 30
let replanned = Planner.daily(&plannerProfile, modules, now, force: true)
check(replanned.tasks.contains { $0.id == tasks[0].id && $0.status == .completed }, "重排后已完成任务保留")
check(replanned.validation?.ok == true, "重排后仍在预算内")

// 4. 判分
print("默写判分")
checkEqual(Recall.judge("Bonjour", "bonjour", "word"), .right, "大小写不计")
checkEqual(Recall.judge("bonjour", "bonjour", "word"), .right, "完全一致")
checkEqual(Recall.judge("ecole", "école", "word"), .near, "缺重音算差一点")
checkEqual(Recall.judge("maison", "maisonnette", "word"), .wrong, "拼错算错")
checkEqual(Recall.judge("   ", "bonjour", "word"), nil, "空输入不判分")
checkEqual(Recall.judge("cadeaux", "cadeau(x)", "word"), .right, "括号复数写法")
checkEqual(Recall.judge("amie", "ami, e", "word"), .right, "阴阳性简写")
checkEqual(Recall.judge("6CO2 + 6H2O → C6H12O6 + 6O2", "6CO₂ + 6H₂O → C₆H₁₂O₆ + 6O₂", "chem"), .right, "下标还原后化学式相等")
checkEqual(Recall.judge("the hypothesis", "hypothesis", "term"), .right, "术语忽略冠词")
check(Recall.hint("je m'appelle", "word").contains("2 个词"), "提示给出词数")
check(Recall.isDictatableFormula("6CO₂ + 6H₂O → C₆H₁₂O₆ + 6O₂"), "化学式可默写")
check(!Recall.isDictatableFormula("二氧化碳 + 水 → 葡萄糖 + 氧气"), "含中文的表达式不可默写")

// 5. 待核对不写入记忆、不进曲线
print("待核对与统计口径")
var statsProfile = Profile()
Planner.hydrate(&statsProfile, name: "Bella")
let term = modules["bio"]!.points[1]
let event = Engine.log(&statsProfile, term, now: now - Clock.dayMilliseconds, event: Engine.EventInput(
    origin: "quiz", verdict: .pending, assessment: .pending, method: "handwriting", dimension: "expression"))
check(statsProfile.memory[term.id] == nil, "待核对不产生记忆记录")
checkEqual(statsProfile.mastery[term.id]?["expression"]?.pending, 1, "待核对计入 mastery.pending")
checkEqual(event.assessment, .pending, "事件标记为待核对")
Engine.log(&statsProfile, term, now: now - 3 * Clock.dayMilliseconds, event: Engine.EventInput(
    origin: "quiz", verdict: .right, assessment: .objective, method: "recall"))
Engine.log(&statsProfile, term, now: now, event: Engine.EventInput(
    origin: "quiz", verdict: .right, assessment: .objective, method: "recall"))
let analytics = Analytics.build(statsProfile, modules, catalog: catalog)
checkEqual(analytics.curve.reduce(0) { $0 + $1.total }, 1, "曲线只计一次客观作答")
checkEqual(analytics.curve[2].right, 1, "2–4 天区间命中")
checkEqual(analytics.pending, 1, "待核对计数")

// 6. 备份校验
print("备份校验")
let archive = Planner.archive(profile, "Bella")
let encoder = JSONEncoder()
let archiveData = try! encoder.encode(archive)
let restored = try! Planner.validateArchive(archiveData, modules)
checkEqual(restored.learner, "Bella", "备份恢复学员")
var broken = archive
broken.profile.memory["unknown"] = MemoryRecord(stage: 0, lastReview: 1, dueAt: 2)
let brokenData = try! encoder.encode(broken)
do {
    _ = try Planner.validateArchive(brokenData, modules)
    check(false, "未知知识点应被拒绝")
} catch {
    check(true, "未知知识点被拒绝：\(error.localizedDescription)")
}

// 7. 旧数据迁移
print("旧数据迁移")
var legacyProfile = Profile()
var raw = LegacyMigration.Raw()
raw.french = ["e1": ["stage": 2, "lastReview": 1_700_000_000, "dueAt": 1_700_100_000]]
raw.science = ["b38": ["stage": 3, "lastReview": 1_700_000_000, "dueAt": 1_700_200_000],
               "ff01": ["stage": 1, "lastReview": 1_700_000_000, "dueAt": 1_700_300_000]]
LegacyMigration.apply(raw, to: &legacyProfile, catalog: catalog)
checkEqual(legacyProfile.memory["e1"]?.stage, 2, "法语记录按原 id 迁移")
checkEqual(legacyProfile.memory["bio:b38"]?.stage, 3, "知识点记录映射到课程 id")
checkEqual(legacyProfile.memory["bio:formula:f01"]?.stage, 1, "公式记录映射到 formula id")
checkEqual(legacyProfile.memory["e1"]?.lastReview, 1_700_000_000_000, "秒转毫秒")

// 8. 出题
print("出题")
var rng = LCG(state: 42)
var questionProfile = Profile()
Planner.hydrate(&questionProfile, name: "Bella")
for (index, id) in Catalog.order.enumerated() {
    guard let module = modules[id] else { continue }
    var generator = LCG(state: UInt64(100 + index))
    guard let q = Engine.question(module: module, way: .choice, kind: .point, rng: &generator) else {
        check(false, "\(id) 出题失败")
        continue
    }
    checkEqual(q.choices.count, 4, "\(id) 四选一四个选项")
    check(q.choices.contains { $0.id == q.item.id }, "\(id) 正确项在选项中")
    checkEqual(Set(q.choices.map { $0.label }).count, q.choices.count, "\(id) 选项文案不重复")
    check(!q.prompt.isEmpty && !q.answer.isEmpty, "\(id) 题干与答案非空")
}
let recallQuestion = Engine.question(module: modules["bio"]!, way: .recall, kind: .formula, rng: &rng)
check(recallQuestion.map { $0.answer.contains("→") } ?? false, "默写模式取公式原文")

// 9. 卡组
print("卡组")
var deckProfile = Profile()
Planner.hydrate(&deckProfile, name: "Bella")
let deckModule = modules["enavant"]!
let deck = Engine.remaining(deckModule, &deckProfile, now)
check(deck.count > 0, "新档案有卡组（\(deck.count) 张）")
checkEqual(deck.count, min(deckModule.points.count, 20), "新档案取 20 张新卡")
if let first = deck.first {
    Engine.rate(&deckProfile, first, remember: true, now)
    let after = Engine.remaining(deckModule, &deckProfile, now)
    checkEqual(after.count, deck.count - 1, "答完一张后卡组减少一张")
}

print("")
print("\(checks - failures)/\(checks) 项通过")
if failures > 0 {
    print("失败 \(failures) 项")
    exit(1)
}
