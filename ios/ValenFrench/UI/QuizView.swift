import SwiftUI

struct QuizView: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        let screen = store.screen
        VStack(spacing: 0) {
            configBar(screen)
            if let question = screen.question {
                questionCard(question)
                if question.answered {
                    Button("下一题 →") { store.nextQuestion() }
                        .buttonStyle(PrimaryButtonStyle(full: true))
                        .padding(.top, 10)
                }
            } else {
                Surface {
                    SubText("当前模块没有可出的题目。")
                }
            }
        }
    }

    // MARK: 配置条

    private func configBar(_ screen: Screen) -> some View {
        Surface(padding: 12) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 7) {
                    Button { store.toggleConfig() } label: {
                        HStack(spacing: 4) {
                            Text("\(screen.wayLabel) · \(screen.inputLabel) · \(screen.seconds)秒")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.sub)
                                .lineLimit(1)
                            Image(systemName: screen.configOpen ? "chevron.up" : "chevron.down")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.sub)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("答题设置，\(screen.wayLabel)，\(screen.inputLabel)，每题 \(screen.seconds) 秒")
                    .accessibilityHint("展开或收起设置")

                    Spacer(minLength: 0)

                    if screen.timed {
                        Text("\(screen.countdown)s")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.primary)
                            .monospacedDigit()
                    }
                    Button { store.toggleTimer() } label: {
                        Text(screen.timed ? (screen.paused ? "继续" : "暂停") : "连续练习")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 44)
                            .background(Theme.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    if screen.timed {
                        Button { store.cancelTimer() } label: {
                            Text("停止")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.primary)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 44)
                                .background(Theme.soft)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if screen.configOpen {
                    VStack(alignment: .leading, spacing: 8) {
                        chips([("四选一", screen.way == .choice, { store.setWay(.choice) }),
                               ("默写", screen.way == .recall, { store.setWay(.recall) })])
                        if screen.moduleKind != .french {
                            chips([("术语互译", screen.quizKind == .point, { store.setQuizKind(.point) }),
                                   ("公式配对", screen.quizKind == .formula, { store.setQuizKind(.formula) })])
                        }
                        chips([("键盘", screen.inputMode == .keyboard, { store.setInputMode(.keyboard) }),
                               ("手写", screen.inputMode == .handwriting, { store.setInputMode(.handwriting) })])
                        HStack {
                            Text("每题秒数")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.sub)
                            Spacer(minLength: 0)
                            TextField("15", value: Binding(
                                get: { screen.seconds },
                                set: { store.setSeconds($0) }
                            ), format: .number)
                            .numberPadInput()
                            .multilineTextAlignment(.center)
                            .font(.system(size: 14))
                            .frame(width: 70)
                            .padding(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(Theme.line, lineWidth: 0.5)
                            )
                        }
                    }
                    .padding(.top, 9)
                    .overlay(alignment: .top) {
                        Rectangle().fill(Theme.line).frame(height: 0.5)
                    }
                }
            }
        }
        .padding(.bottom, 14)
    }

    private func chips(_ items: [(String, Bool, () -> Void)]) -> some View {
        HStack(spacing: 7) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Button(action: item.2) {
                    Text(item.0)
                        .font(.system(size: 11.5))
                        .foregroundStyle(item.1 ? .white : Theme.sub)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 44)
                        .background(item.1 ? Theme.primary : Theme.soft)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(item.1 ? [.isSelected] : [])
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: 题目

    private func questionCard(_ question: QuestionView) -> some View {
        Surface {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Pill(text: store.screen.quizTag)
                    Spacer(minLength: 8)
                    Text(question.stage)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub)
                }

                Text(question.prompt)
                    .font(.system(size: 23, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)

                if store.screen.way == .choice {
                    VStack(spacing: 9) {
                        ForEach(question.choices) { choice in
                            Button { store.choose(choice.id) } label: {
                                HStack {
                                    Text(choice.label)
                                        .font(.system(size: 14))
                                        .foregroundStyle(color(choice, question))
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 13)
                                .frame(maxWidth: .infinity)
                                .background(background(choice, question))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(border(choice, question), lineWidth: 0.5)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(question.answered)
                            .accessibilityLabel(choiceLabel(choice, question))
                            .accessibilityAddTraits(choice.id == question.picked ? [.isSelected] : [])
                        }
                    }
                } else {
                    if store.screen.inputMode == .handwriting {
                        InkCanvas()
                            .frame(height: 150)
                            .background(Theme.paper)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Theme.line, lineWidth: 0.5)
                            )
                            .accessibilityLabel("手写答题区")
                            .accessibilityHint("手写内容只记为待核对。需要判分请切换到键盘输入。")
                        HStack {
                            Button("清空") { store.clearInk() }
                                .buttonStyle(LightButtonStyle())
                            Spacer(minLength: 0)
                        }
                        .padding(.top, 6)
                    } else {
                        TextField("在这里写出答案", text: $store.typedAnswer)
                            .font(.system(size: 17))
                            .disabled(question.answered)
                            .padding(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color(hex: "#d8e5dd"), lineWidth: 0.5)
                            )
                            .plainTextInput()
                            .accessibilityLabel("答案输入框")
                    }
                    if !question.answered {
                        Button("对答案 ↵") { store.submitTypedAnswer() }
                            .buttonStyle(PrimaryButtonStyle(full: true))
                            .padding(.top, 10)
                    }
                }

                if question.answered {
                    feedback(question)
                }
            }
        }
    }

    private func feedback(_ question: QuestionView) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(question.verdict.label)
                .font(.system(size: 13, weight: .bold))
            Text(question.answer)
                .font(.system(size: 16, weight: .bold))
            if !question.example.isEmpty {
                SubText(question.example).padding(.top, 2)
            }
        }
        .foregroundStyle(feedbackColor(question.verdict))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(feedbackBackground(question.verdict))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .padding(.top, 13)
    }

    /// 对错是用颜色区分的，VoiceOver 读不到，这里把颜色承载的信息转成文字。
    private func choiceLabel(_ choice: Choice, _ question: QuestionView) -> String {
        guard question.answered else { return choice.label }
        if choice.id == question.itemId { return choice.label + "，正确答案" }
        if choice.id == question.picked && !question.correct { return choice.label + "，你的选择，错误" }
        return choice.label
    }

    private func background(_ choice: Choice, _ question: QuestionView) -> Color {
        guard question.answered else { return Color(hex: "#f0f6f2") }
        if choice.id == question.itemId { return Color(hex: "#e0f2e7") }
        if choice.id == question.picked && !question.correct { return Color(hex: "#fae9e4") }
        return Color(hex: "#f0f6f2")
    }

    private func color(_ choice: Choice, _ question: QuestionView) -> Color {
        guard question.answered else { return Theme.ink }
        if choice.id == question.itemId { return Color(hex: "#087744") }
        if choice.id == question.picked && !question.correct { return Theme.red }
        return Theme.ink
    }

    private func border(_ choice: Choice, _ question: QuestionView) -> Color {
        guard question.answered else { return .clear }
        if choice.id == question.itemId { return Color(hex: "#88c7a4") }
        if choice.id == question.picked && !question.correct { return Color(hex: "#e5aa9c") }
        return .clear
    }

    private func feedbackColor(_ verdict: Verdict) -> Color {
        switch verdict {
        case .wrong: return Color(hex: "#8d4c37")
        case .near: return Color(hex: "#8f6b20")
        default: return Theme.ink
        }
    }

    private func feedbackBackground(_ verdict: Verdict) -> Color {
        switch verdict {
        case .wrong: return Color(hex: "#fbefea")
        case .near: return Color(hex: "#fff6df")
        default: return Color(hex: "#eaf6ee")
        }
    }
}

/// 手写板：拖动记录笔画，判定为「待核对」而不是直接判对错。
struct InkCanvas: View {
    @EnvironmentObject private var store: LearningStore

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                for stroke in store.inkStrokes where stroke.count > 1 {
                    var path = Path()
                    path.move(to: stroke[0])
                    for point in stroke.dropFirst() { path.addLine(to: point) }
                    context.stroke(path, with: .color(Theme.ink),
                                   style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in store.appendInk(value.location) }
                    .onEnded { _ in store.endStroke() }
            )
            if store.inkStrokes.isEmpty {
                Text("在这里手写答案")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.sub.opacity(0.6))
                    .padding(14)
            }
        }
    }
}
