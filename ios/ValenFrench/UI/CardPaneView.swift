import SwiftUI

struct CardPaneView: View {
    @EnvironmentObject private var store: LearningStore
    @StateObject private var speech = SpeechService()

    var body: some View {
        VStack(spacing: 0) {
            if let card = store.screen.card {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Text("\(store.screen.moduleName) · 今日背诵")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if store.screen.moduleKind != .french {
                            Button { store.flipCard() } label: {
                                Text(store.screen.flip ? "中文 ↻" : "English ↻")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(Theme.primary)
                                    .padding(.horizontal, 11)
                                    .frame(minHeight: 44)
                                    .background(Theme.soft)
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(store.screen.flip ? "翻到中文面" : "翻到英文面")
                        }
                    }
                    .padding(.bottom, 9)

                    ScrollView {
                        cardBody(card)
                            .padding(22)
                    }
                    .scrollIndicators(.hidden)
                    .frame(maxWidth: .infinity)
                    .background(Theme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: Theme.deep.opacity(0.06), radius: 16, x: 0, y: 6)
                    .onTapGesture { store.flipCard() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("双击翻转卡片")
                    .accessibilityAction { store.flipCard() }

                    HStack(spacing: 8) {
                        Button("需要讲解") { store.startExplain(card.item.id) }
                            .buttonStyle(LightButtonStyle(full: true))
                        Button("独立再测") { store.retest() }
                            .buttonStyle(LightButtonStyle(full: true))
                    }
                    .padding(.top, 11)
                    .padding(.bottom, 11)

                    HStack(spacing: 8) {
                        arrow("←", label: "上一张") { store.previousCard() }
                        Button("记住了 ✓") { store.rate(remember: true) }
                            .buttonStyle(PrimaryButtonStyle(full: true))
                        Button("忘记了 ↻") { store.rate(remember: false) }
                            .buttonStyle(LightButtonStyle(full: true))
                        arrow("→", label: "下一张") { store.nextCard() }
                    }
                }
            } else {
                emptyState
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    private func arrow(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol)
                .font(.system(size: 17))
                .foregroundStyle(Theme.sub)
                .frame(width: 44, height: 44)
                .background(Theme.soft)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func cardBody(_ card: CardModel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Pill(text: card.stage)
                Spacer(minLength: 8)
                Text(card.meta)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.sub)
                    .lineLimit(1)
            }

            if card.isWord {
                if store.screen.flip {
                    Text(card.title)
                        .font(.system(size: 23, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .padding(.top, 10)
                    if let example = card.item.example, !example.isEmpty {
                        ReadableBlock(label: "法语例句", text: example)
                            .padding(.top, 11)
                    }
                    if let exampleCn = card.item.exampleCn, !exampleCn.isEmpty {
                        ReadableBlock(label: "例句译文", text: exampleCn)
                            .padding(.top, 11)
                    }
                } else {
                    VStack(spacing: 6) {
                        Text(card.title)
                            .font(.system(size: 34, weight: .bold, design: .serif))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        if !card.pos.isEmpty {
                            SubText(card.pos)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                    .padding(.horizontal, 24)
                    .overlay(alignment: .trailing) {
                        speakButton(text: card.item.fr ?? card.title, language: "fr-FR")
                    }
                }
            } else {
                Text(card.title)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 10)
                if !card.subtitle.isEmpty {
                    SubText(card.subtitle)
                        .padding(.top, 2)
                }
                if !card.formula.isEmpty {
                    Text(card.formula)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                if !card.expression.isEmpty {
                    ReadableBlock(label: card.exprLabel, text: card.expression)
                        .padding(.top, 11)
                }
                if !card.definition.isEmpty {
                    ReadableBlock(label: card.defLabel, text: card.definition)
                        .padding(.top, 11)
                }
                if store.screen.flip {
                    if !card.note.isEmpty {
                        ReadableBlock(label: "补充", text: card.note)
                            .padding(.top, 11)
                    }
                    if !card.keywords.isEmpty {
                        FlexibleTags(items: card.keywords.map { $0.en + " · " + $0.cn })
                            .padding(.top, 10)
                    }
                    if !card.lcTip.isEmpty {
                        AnswerBlock(label: "LC 答题提示", text: card.lcTip)
                            .padding(.top, 11)
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 0) {
            Text("✓")
                .font(.system(size: 40))
                .foregroundStyle(Theme.primary)
            Text("今天的卡组已完成")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Theme.ink)
                .padding(.top, 8)
            SubText("可以查看知识点、浏览全部，或进入复习计划。")
                .multilineTextAlignment(.center)
                .padding(.top, 4)
                .padding(.bottom, 14)
            Button("查看复习计划") { store.selectTab(.plan) }
                .buttonStyle(PrimaryButtonStyle(full: true))
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 18)
        .padding(.vertical, 30)
        .background(Theme.paper)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func speakButton(text: String, language: String) -> some View {
        Button { speech.speak(text, language: language) } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.primary)
                .frame(width: 44, height: 44)
                .background(Theme.soft)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("朗读")
    }
}

/// 自动换行的标签组（关键词）
struct FlexibleTags: View {
    let items: [String]

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { tag in
                Text(tag)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Theme.soft)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
        }
    }
}

/// 逐行排布的布局：宽度不够就换行，用于关键词标签。
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: width, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var x = bounds.minX, y = bounds.minY, lineHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
