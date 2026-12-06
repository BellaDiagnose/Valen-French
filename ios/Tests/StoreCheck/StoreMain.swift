import Foundation




struct MemoryStorage: LearningStorage {
    var database: LearningDatabase?
    var saves = 0

    func load() -> LearningDatabase? { database }

    func save(_ database: LearningDatabase) {}
}

@main
struct StoreCheck {
    static func main() async {
        await MainActor.run { run() }
    }

    @MainActor
    static func run() {
        var failures = 0
        var checks = 0

        func check(_ condition: Bool, _ name: String) {
            checks += 1
            if condition { print("  ✓ \(name)") } else { failures += 1; print("  ✗ \(name)") }
        }

        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let url = root.appendingPathComponent("ios/ValenFrench/Resources/Data.json")
        guard let data = try? Data(contentsOf: url) else {
            print("找不到 Data.json")
            exit(1)
        }
        let catalog: Catalog
        do { catalog = try Catalog.build(data: data) } catch {
            print("Data.json 解码失败：\(error)")
            exit(1)
        }

        var storage = MemoryStorage()
        storage.database = LearningDatabase.fresh()
        let store = LearningStore(catalog: catalog, storage: storage)

        print("首页")
        var screen = store.screen
        check(screen.page == .home, "默认进入首页")
        check(screen.modules.count == 4, "四门课程")
        check(screen.tasks.count == 4, "今日四个任务")
        check(screen.totals.total == 613 + 1141 + 76 + 56, "总条目数 \(screen.totals.total)")
        check(screen.minutes == 30, "默认 30 分钟预算")
        check(screen.streak >= 1, "连续天数不为 0")

        print("切科目与卡片")
        store.openModule("enavant")
        screen = store.screen
        check(screen.page == .study, "进入学习页")
        check(screen.card != nil, "有卡片")
        check(!screen.deckEmpty, "卡组非空")
        check(screen.cardPane, "卡片面板模式")

        let firstId = screen.card?.item.id
        store.rate(remember: true)
        screen = store.screen
        check(screen.card?.item.id != firstId, "答完推进到下一张")
        check(screen.ring.done >= 1, "今日完成数增加")

        check(store.screen.cardFront != nil && store.screen.cardBack != nil, "正反两面同时建模")
        check(store.screen.cardFaceLabel == "词汇 · 记忆", "正面标签是记忆")
        store.flipCard()
        check(store.screen.flip, "翻转状态切换")
        check(store.screen.cardFaceLabel == "例句 · 用法", "背面标签是例句")
        check(store.screen.cardBack?.defLabel == "英文解释", "背面保留英文释义")
        store.previousCard()
        store.nextCard()
        check(store.screen.page == .study, "前后翻页不崩")

        print("自测")
        store.selectTab(.quiz)
        screen = store.screen
        check(screen.question != nil, "进入自测自动出题")
        if let question = screen.question {
            check(question.choices.count == 4, "四选一四项")
            store.choose(question.choices[0].id)
            screen = store.screen
            check(screen.question?.answered == true, "选择后标记已答")
            check(screen.question?.verdict != .skipped, "给出判定")
        }
        store.nextQuestion()
        check(store.screen.question?.answered == false, "下一题重置状态")

        store.setWay(.recall)
        store.setInputMode(.handwriting)
        store.appendInk(CGPoint(x: 10, y: 10))
        store.appendInk(CGPoint(x: 30, y: 24))
        store.endStroke()
        check(store.inkStrokes.count == 1, "手写笔画被记录")
        store.submitTypedAnswer()
        check(store.screen.question?.verdict == .pending, "手写提交标记待核对")
        store.clearInk()
        check(store.inkStrokes.isEmpty, "清空手写")

        print("知识点 / 公式 / 计划")
        store.selectTab(.points)
        check(store.screen.grammar.count > 0, "法语知识点按单元分组（\(store.screen.grammar.count)）")
        store.selectTab(.reference)
        check(store.screen.verbForms.count == 6, "变位表六个人称")
        check(store.screen.tenses.count == 5, "五个时态")
        store.setVerb(3)
        store.setTense(2)
        check(!store.screen.verbForms.isEmpty, "切换动词与时态后有变形")
        store.selectTab(.plan)
        check(store.screen.groups.count == 4, "四组状态")
        store.selectFilter(.fresh)
        check(store.screen.filterId == "fresh", "筛选切换")
        check(store.screen.list.count > 0, "新卡分组有条目")
        store.loadMore()

        print("科学模块与讲解")
        store.openModule("bio")
        screen = store.screen
        check(screen.moduleKind == .science, "生物是科学模块")
        check(screen.card != nil, "生物卡组有卡片")
        check(store.screen.cardFront?.defLabel == "中文解释", "科学卡正面是中文")
        check(store.screen.cardFaceLabel == "知识点 · 记忆", "科学卡正面标签")
        store.flipCard()
        check(store.screen.card?.defLabel == "英文解释", "翻转后显示英文解释")
        check(store.screen.cardFaceLabel == "英文 · 补充", "科学卡背面标签")
        if let item = store.screen.card?.item {
            store.startExplain(item.id)
            check(store.screen.tab == .explain, "进入讲解页")
            store.explainDraft = "用自己的话解释一遍"
            store.saveExplanation()
            check(store.screen.notice.contains("待核对"), "解释保存为待核对")
        }

        print("设置与备份")
        store.openSettings()
        check(store.screen.page == .settings, "进入设置")
        store.changeStudent("Valen")
        check(store.screen.student == "Valen", "切换学员")
        check(store.screen.minutes == 20, "Valen 预算 20 分钟")
        store.setMinutes(60)
        check(store.screen.minutes == 60, "预算改为 60")
        store.setBase("https://example.com/v1")
        check(store.profileBase == "https://example.com/v1", "代理地址保存")

        guard let archive = store.exportArchive() else {
            print("  ✗ 导出失败")
            exit(1)
        }
        check(archive.count > 1000, "导出备份 \(archive.count) 字节")
        do {
            try store.importArchive(archive)
            check(true, "恢复自己的备份")
        } catch {
            check(false, "恢复自己的备份：\(error.localizedDescription)")
        }

        print("学习记录")
        store.openAnalytics()
        check(store.screen.page == .analytics, "进入学习记录")
        check(store.screen.analytics.stages.count == 8, "八档记忆阶段")
        check(store.screen.analytics.curve.count == 6, "六段间隔曲线")
        check(store.screen.analytics.recent.count >= 0, "近期记录可读")

        print("重复重建")
        for _ in 0 ..< 20 {
            store.toggleMenu()
            store.goHome()
            store.openModule("chem")
            store.selectTab(.plan)
        }
        check(store.screen.modules.count == 4, "反复切换后仍一致")

        print("")
        print("\(checks - failures)/\(checks) 项通过")
        if failures > 0 {
            print("失败 \(failures) 项")
            exit(1)
        }
    }
}
