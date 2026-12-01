import SwiftUI

// MARK: - 知识点

struct PointsView: View {
    @EnvironmentObject private var store: LearningStore
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let screen = store.screen
        VStack(spacing: 0) {
            // 超大字号下标题会被计数挤成两行，改纵向堆叠
            Group {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 2) {
                        pointsTitle(screen)
                        pointsCount(screen)
                    }
                } else {
                    HStack(alignment: .firstTextBaseline) {
                        pointsTitle(screen)
                        Spacer(minLength: 8)
                        pointsCount(screen)
                    }
                }
            }
            .padding(.bottom, 10)

            if screen.moduleKind == .french {
                ForEach(screen.grammar) { section in
                    Surface {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(section.lesson)
                                .adaptiveFont(11)
                                .foregroundStyle(Theme.primary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Theme.soft)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                .padding(.bottom, 8)
                            Text(section.topic)
                                .adaptiveFont(16, weight: .bold)
                                .foregroundStyle(Theme.ink)
                            ForEach(Array(section.points.enumerated()), id: \.offset) { _, point in
                                Text(point)
                                    .adaptiveFont(13)
                                    .foregroundStyle(Theme.ink)
                                    .lineSpacing(3)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(11)
                                    .background(Color(hex: "#f2f7f3"))
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                    .padding(.top, 8)
                            }
                        }
                    }
                    .padding(.bottom, 14)
                }
            } else {
                ForEach(screen.points) { point in
                    Button { store.showDetail(point.id) } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(point.meta)
                                .adaptiveFont(11)
                                .foregroundStyle(Theme.primary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Theme.soft)
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                .padding(.bottom, 8)
                            Text(point.cn)
                                .adaptiveFont(15, weight: .bold)
                                .foregroundStyle(Theme.ink)
                            Text(point.en)
                                .adaptiveFont(13)
                                .foregroundStyle(Theme.primary)
                                .padding(.top, 2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(15)
                        .background(Theme.paper)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: Theme.deep.opacity(0.06), radius: 16, x: 0, y: 6)
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 10)
                }
                if screen.hasMorePoints {
                    Button("继续显示") { store.loadMore() }
                        .buttonStyle(LightButtonStyle(full: true))
                        .padding(.bottom, 10)
                }
            }

            if let detail = screen.detail {
                detailCard(detail)
                    .padding(.bottom, 14)
            }
        }
    }

    private func pointsTitle(_ screen: Screen) -> some View {
        Text("\(screen.moduleName) · 知识点速查")
            .adaptiveFont(16, weight: .bold)
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private func pointsCount(_ screen: Screen) -> some View {
        Text(screen.moduleKind == .french
             ? "\(screen.grammar.count) 个单元"
             : "共 \(screen.points.count) 条")
            .adaptiveFont(11)
            .foregroundStyle(Theme.sub)
            .lineLimit(1)
    }

    private func detailCard(_ item: Item) -> some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(item.cn)
                        .adaptiveFont(16, weight: .bold)
                        .foregroundStyle(Theme.ink)
                    Spacer(minLength: 8)
                    Text(item.en ?? "")
                        .adaptiveFont(11)
                        .foregroundStyle(Theme.sub)
                }
                if let defCn = item.defCn, !defCn.isEmpty {
                    ReadableBlock(label: "中文解释", text: defCn).padding(.top, 11)
                }
                if let defEn = item.defEn, !defEn.isEmpty {
                    ReadableBlock(label: "英文解释", text: defEn).padding(.top, 11)
                }
                if let tip = item.lcTip, !tip.isEmpty {
                    AnswerBlock(label: "LC 答题提示", text: tip).padding(.top, 11)
                }
                HStack(spacing: 8) {
                    Button("独立再测") { store.retest() }
                        .buttonStyle(LightButtonStyle(full: true))
                    Button("收起") { store.showDetail(nil) }
                        .buttonStyle(LightButtonStyle(full: true))
                }
                .padding(.top, 12)
            }
        }
    }
}

// MARK: - 变位表

struct ReferenceView: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        let screen = store.screen
        VStack(spacing: 0) {
            if screen.moduleKind == .french {
                Surface {
                    VStack(alignment: .leading, spacing: 0) {
                        selectorRow(label: "动词") {
                            Menu {
                                ForEach(Array(screen.verbs.enumerated()), id: \.offset) { index, name in
                                    Button(name) { store.setVerb(index) }
                                }
                            } label: {
                                selectBox("\(screen.verbName) · \(screen.verbCn)")
                            }
                        }
                        selectorRow(label: "时态") {
                            Menu {
                                ForEach(Array(screen.tenses.enumerated()), id: \.offset) { index, name in
                                    Button(name) { store.setTense(index) }
                                }
                            } label: {
                                selectBox("\(screen.tenseLabel)")
                            }
                        }

                        Text(screen.verbName)
                            .adaptiveFont(19, weight: .bold)
                            .foregroundStyle(Theme.ink)
                            .padding(.top, 6)
                        SubText("\(screen.verbCn) · \(screen.verbGroup)")

                        VStack(spacing: 0) {
                            HStack {
                                Text("人称").frame(width: 90, alignment: .leading)
                                Text(screen.tenseLabel).frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .adaptiveFont(11)
                            .foregroundStyle(Theme.sub)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 7)
                            .background(Color(hex: "#eef5ef"))

                            ForEach(Array(screen.verbForms.enumerated()), id: \.offset) { index, form in
                                HStack {
                                    Text(index < screen.persons.count ? screen.persons[index] : "")
                                        .frame(width: 90, alignment: .leading)
                                        .foregroundStyle(Theme.sub)
                                    Text(form)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .foregroundStyle(Theme.primary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                }
                                .adaptiveFont(13)
                                .padding(.vertical, 9)
                                .padding(.horizontal, 7)
                                .overlay(alignment: .bottom) {
                                    Rectangle().fill(Theme.line).frame(height: 0.5)
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .padding(.top, 9)
                    }
                }
                .padding(.bottom, 14)

                Surface {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("记忆间隔")
                            .adaptiveFont(16, weight: .bold)
                            .foregroundStyle(Theme.ink)
                        SubText("1 → 2 → 4 → 7 → 15 → 30 → 60 天；变位与词汇分开评分。")
                    }
                }
                .padding(.bottom, 14)
            } else {
                Surface {
                    SubText("公式已在「公式」卡片中按天复习；这里只保留变位表。")
                }
                .padding(.bottom, 14)
            }
        }
    }

    private func selectorRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .adaptiveFont(12)
                .foregroundStyle(Theme.sub)
                .lineLimit(1)
                .frame(minWidth: 48, alignment: .leading)
            content()
        }
        .padding(.bottom, 9)
    }

    private func selectBox(_ text: String) -> some View {
        HStack(spacing: 6) {
            Text(text)
                .adaptiveFont(14)
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Image(systemName: "chevron.down")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.sub)
        }
        .padding(10)
        .frame(minHeight: 43)
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color(hex: "#d8e5dd"), lineWidth: 0.5)
        )
    }
}

// MARK: - 复习计划

struct PlanView: View {
    @EnvironmentObject private var store: LearningStore
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let screen = store.screen
        VStack(spacing: 0) {
            Surface {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("今日进度")
                            .adaptiveFont(15, weight: .bold)
                            .foregroundStyle(Theme.ink)
                        Spacer(minLength: 0)
                        SubText("\(screen.ring.done) / \(screen.ring.total)")
                    }
                    ProgressBar(value: Double(screen.ring.percent) / 100, height: 5)
                        .padding(.top, 8)
                        .padding(.bottom, 12)
                    Button("开始今日背诵") { store.selectTab(.card) }
                        .buttonStyle(PrimaryButtonStyle(full: true))
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            Button("只看待复习 · \(screen.dueCount)") { store.selectFilter(.due) }
                                .buttonStyle(LightButtonStyle(full: true))
                            Button("设置 · 今日方案") { store.openSettings() }
                                .buttonStyle(LightButtonStyle(full: true))
                        }
                        VStack(spacing: 8) {
                            Button("只看待复习 · \(screen.dueCount)") { store.selectFilter(.due) }
                                .buttonStyle(LightButtonStyle(full: true))
                            Button("设置 · 今日方案") { store.openSettings() }
                                .buttonStyle(LightButtonStyle(full: true))
                        }
                    }
                    .padding(.top, 8)
                }
            }
            .padding(.bottom, 14)

            // 四个筛选块一行排不下时（超大字号）改两列，标签才不会被截成「今日待…」
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7),
                                     count: typeSize.isAccessibilitySize ? 2 : 4),
                      spacing: 7) {
                ForEach(screen.groups) { group in
                    Button {
                        if let bucket = Bucket(rawValue: group.id) { store.selectFilter(bucket) }
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(group.count)")
                                .adaptiveFont(22, weight: .heavy)
                                .foregroundStyle(Theme.primary)
                            Text(group.label)
                                .adaptiveFont(11)
                                .foregroundStyle(Theme.sub)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Theme.paper)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(group.id == screen.filterId ? Theme.primary : Color.clear, lineWidth: 2)
                        )
                        .shadow(color: Theme.deep.opacity(0.06), radius: 16, x: 0, y: 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 14)

            Surface {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(screen.filterLabel) · \(screen.list.count)")
                        .adaptiveFont(15, weight: .bold)
                        .foregroundStyle(Theme.ink)
                    Text("点任意条目，从这一条开始成组复习。")
                        .adaptiveFont(11)
                        .foregroundStyle(Theme.sub)
                        .padding(.top, 2)
                        .padding(.bottom, 4)

                    ForEach(screen.list) { row in
                        Button { store.browse(row.id) } label: {
                            HStack(spacing: 9) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(row.label)
                                        .adaptiveFont(13, weight: .semibold)
                                        .foregroundStyle(Theme.ink)
                                        .lineLimit(1)
                                    Text(row.sub)
                                        .adaptiveFont(11)
                                        .foregroundStyle(Theme.sub)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Text(row.stage)
                                    .adaptiveFont(11)
                                    .foregroundStyle(Theme.primary)
                                    .lineLimit(1)
                            }
                            .padding(.vertical, 11)
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(Theme.line).frame(height: 0.5)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    if screen.list.isEmpty {
                        SubText("这一组暂无条目。").padding(.top, 8)
                    }
                    if screen.hasMoreList {
                        Button("继续显示") { store.loadMore() }
                            .buttonStyle(LightButtonStyle(full: true))
                            .padding(.top, 10)
                    }
                }
            }
            .padding(.bottom, 14)
        }
    }
}

// MARK: - 讲解

struct ExplainView: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        let screen = store.screen
        let item = screen.detail ?? screen.card?.item
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                Pill(text: "自由解释 · 与术语记忆分开")
                Text(item?.cn ?? "")
                    .adaptiveFont(19, weight: .bold)
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 8)
                SubText("先用自己的话解释，再尝试用目标语言表达。")
                    .padding(.top, 3)

                if let defCn = item?.defCn, !defCn.isEmpty {
                    ReadableBlock(label: "中文解释", text: defCn).padding(.top, 11)
                }
                if let defEn = item?.defEn, !defEn.isEmpty {
                    ReadableBlock(label: "英文解释", text: defEn).padding(.top, 11)
                }
                if let tip = item?.lcTip, !tip.isEmpty {
                    AnswerBlock(label: "LC 答题提示", text: tip).padding(.top, 11)
                }

                TextEditor(text: $store.explainDraft)
                    .adaptiveFont(14)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 125)
                    .padding(10)
                    .background(Theme.paper)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(Theme.line, lineWidth: 0.5)
                    )
                    .padding(.top, 10)
                    .overlay(alignment: .topLeading) {
                        if store.explainDraft.isEmpty {
                            Text("不要照抄定义，写出自己的理解。")
                                .adaptiveFont(14)
                                .foregroundStyle(Theme.sub.opacity(0.7))
                                .padding(.top, 28)
                                .padding(.leading, 15)
                                .allowsHitTesting(false)
                        }
                    }

                HStack(spacing: 8) {
                    Button("保存解释（待核对）") { store.saveExplanation() }
                        .buttonStyle(PrimaryButtonStyle(full: true))
                    Button("独立再测") { store.retest() }
                        .buttonStyle(LightButtonStyle(full: true))
                }
                .padding(.top, 12)
            }
        }
        .padding(.bottom, 14)
    }
}
