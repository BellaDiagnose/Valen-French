import Foundation

/// core/recall.js 的 Swift 版：默写判分三档、提示骨架、公式是否可默写。
enum Recall {
    private static let accents: [Character: String] = [
        "à": "a", "á": "a", "â": "a", "ä": "a", "å": "a", "ã": "a",
        "ç": "c",
        "è": "e", "é": "e", "ê": "e", "ë": "e",
        "ì": "i", "í": "i", "î": "i", "ï": "i",
        "ñ": "n",
        "ò": "o", "ó": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o",
        "ù": "u", "ú": "u", "û": "u", "ü": "u",
        "ý": "y", "ÿ": "y",
        "œ": "oe", "æ": "ae", "ß": "ss",
    ]

    private static let subscripts: [Character: Character] = [
        "₀": "0", "₁": "1", "₂": "2", "₃": "3", "₄": "4",
        "₅": "5", "₆": "6", "₇": "7", "₈": "8", "₉": "9",
    ]

    private static let superscripts: [Character: Character] = [
        "⁰": "0", "¹": "1", "²": "2", "³": "3", "⁴": "4",
        "⁵": "5", "⁶": "6", "⁷": "7", "⁸": "8", "⁹": "9",
        "⁺": "+", "⁻": "-",
    ]

    private static let articles = ["the ", "a ", "an "]

    // MARK: 归一化

    static func base(_ text: String?) -> String {
        var value = text ?? ""
        for (from, to) in [("’", "'"), ("‘", "'"), ("`", "'"), ("´", "'")] {
            value = value.replacingOccurrences(of: from, with: to)
        }
        for dash in ["‐", "‑", "–", "—"] {
            value = value.replacingOccurrences(of: dash, with: "-")
        }
        value = value.replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
            .replacingOccurrences(of: "，", with: ",")
            .replacingOccurrences(of: "、", with: ",")
        value = value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return value.trimmingCharacters(in: .whitespaces).lowercased()
    }

    static func strict(_ text: String?) -> String {
        let punctuation = Set(".,;:!?。；：！？")
        return String(base(text).filter { !punctuation.contains($0) })
            .trimmingCharacters(in: .whitespaces)
    }

    static func loose(_ text: String?) -> String {
        var out = ""
        for character in base(text) {
            out += accents[character] ?? String(character)
        }
        return String(out.filter { !" '-".contains($0) })
    }

    static func chem(_ text: String?) -> String {
        var value = base(text)
        for bracket in ["〖", "〗", "［", "］", "【", "】"] {
            value = value.replacingOccurrences(of: bracket, with: "")
        }
        for arrow in ["⟶", "⇌", "->", "=>", "-->", "—>", "→"] {
            value = value.replacingOccurrences(of: arrow, with: "→")
        }
        var mapped = ""
        for character in value {
            if let digit = subscripts[character] { mapped.append(digit) }
            else if let symbol = superscripts[character] { mapped.append(symbol) }
            else { mapped.append(character) }
        }
        for multiplication in ["·", "*"] {
            mapped = mapped.replacingOccurrences(of: multiplication, with: "×")
        }
        mapped = mapped.replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "／", with: "/")
            .replacingOccurrences(of: "=", with: "→")
        return mapped.split(whereSeparator: { $0.isWhitespace }).joined()
    }

    static func stripArticle(_ text: String) -> String {
        for article in articles where text.hasPrefix(article) {
            return String(text.dropFirst(article.count))
        }
        return text
    }

    // MARK: 判分

    /// 法语词条的合法写法：ton/ta/tes、cadeau(x)、animal (animaux)、ami, e
    static func wordVariants(_ answer: String?) -> [String] {
        var out: [String] = []
        var seen = Set<String>()

        func push(_ text: String) {
            let trimmed = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
            guard !trimmed.isEmpty, !seen.contains(trimmed) else { return }
            seen.insert(trimmed)
            out.append(trimmed)
        }

        func add(_ text: String) {
            push(text)
            for part in text.split(separator: "/", omittingEmptySubsequences: false) {
                let piece = String(part)
                push(piece)
                let comma = piece.split(separator: ",", omittingEmptySubsequences: false)
                if comma.count == 2 {
                    let head = comma[0].trimmingCharacters(in: .whitespaces)
                    let tail = comma[1].trimmingCharacters(in: .whitespaces)
                    push(head)
                    push(head + tail)
                }
            }
        }

        let answer = answer ?? ""
        add(answer)

        // 括号补充：cadeau(x) → cadeaux；animal (animaux) → animaux
        if let open = answer.firstIndex(of: "("),
           let close = answer[open...].firstIndex(of: ")") {
            let before = String(answer[answer.startIndex ..< open])
            let inner = String(answer[answer.index(after: open) ..< close]).trimmingCharacters(in: .whitespaces)
            let after = String(answer[answer.index(after: close)...])
            let stem = (before + after).trimmingCharacters(in: .whitespaces)
            add(stem)
            if !inner.isEmpty {
                add(stem + inner)
                add(inner)
                if let space = stem.firstIndex(of: " ") {
                    add(String(stem[stem.startIndex ..< space]) + " " + inner)
                }
            }
        }
        return out
    }

    /// 空输入返回 nil（调用方提示「先写出答案」），否则给出三档判定。
    static func judge(_ input: String?, _ answer: String?, _ kind: String) -> Verdict? {
        let typed = (input ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { return nil }
        let want = answer ?? ""
        let targets = kind == "word" ? wordVariants(want) : [want]

        let rank: [Verdict: Int] = [.wrong: 1, .near: 2, .right: 3]
        var best: Verdict = .wrong
        for target in targets {
            let result = judgeOne(typed, target, kind)
            if (rank[result] ?? 0) > (rank[best] ?? 0) { best = result }
        }
        return best
    }

    private static func judgeOne(_ typed: String, _ want: String, _ kind: String) -> Verdict {
        if kind == "chem" {
            let left = chem(typed), right = chem(want)
            if left == right { return .right }
            if left.replacingOccurrences(of: " ", with: "") == right.replacingOccurrences(of: " ", with: "") { return .near }
            return .wrong
        }
        let left = strict(typed), right = strict(want)
        if left == right { return .right }
        if kind == "term" && stripArticle(left) == stripArticle(right) { return .right }
        if loose(typed) == loose(want) { return .near }
        if kind == "term" && stripArticle(loose(typed)) == stripArticle(loose(want)) { return .near }
        return .wrong
    }

    // MARK: 提示

    static func letterCount(_ text: String?) -> Int {
        (text ?? "").filter { $0.isLetter && $0.isASCII || "àáâäåãçèéêëìíîïñòóôöõøùúûüýÿœæß".contains($0) }.count
    }

    static func firstLetter(_ text: String?) -> String {
        guard let character = (text ?? "").first(where: { $0.isLetter }) else { return "" }
        return String(character)
    }

    /// 只给骨架，不给答案。
    static func hint(_ answer: String?, _ kind: String) -> String {
        let text = (answer ?? "").trimmingCharacters(in: .whitespaces)
        if kind == "chem" {
            let sides = text.split(whereSeparator: { "→⟶⇌".contains($0) })
                .map(String.init)
                .flatMap { $0.components(separatedBy: "->") }
            if sides.count == 2 {
                func count(_ part: String) -> Int {
                    part.split(separator: "+").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count
                }
                return "箭头左边 \(count(sides[0])) 个物质 · 右边 \(count(sides[1])) 个物质"
            }
            let head = String(text.prefix(2))
            return "没有箭头，左右用 = 相连 · 前两个字符是“\(head)”"
        }
        let words = text.split(whereSeparator: { $0.isWhitespace }).count
        var parts = ["首字母 \(firstLetter(text))"]
        if words > 1 { parts.append("\(words) 个词") }
        parts.append("\(letterCount(text)) 个字母")
        return parts.joined(separator: " · ")
    }

    /// 公式类词条才适合默写：纯文字描述、列表、含中文的条目跳过。
    static func isDictatableFormula(_ formula: String) -> Bool {
        guard formula.count >= 5 else { return false }
        guard formula.contains(where: { $0.isASCII && $0.isLetter }) else { return false }
        let hasCJK = formula.unicodeScalars.contains { scalar in
            (0x4E00 ... 0x9FA5).contains(scalar.value)
                || (0x3000 ... 0x303F).contains(scalar.value)
                || (0xFF00 ... 0xFFEF).contains(scalar.value)
        }
        guard !hasCJK else { return false }
        if formula.contains("→") || formula.contains("=") { return true }
        // [A-Za-z]\s*[=×÷/]
        let characters = Array(formula)
        for index in characters.indices where characters[index].isASCII && characters[index].isLetter {
            var cursor = index + 1
            while cursor < characters.count, characters[cursor].isWhitespace { cursor += 1 }
            if cursor < characters.count, "=×÷/".contains(characters[cursor]) { return true }
        }
        return false
    }
}
