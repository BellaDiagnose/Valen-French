import Foundation

// MARK: - 题库条目

enum ItemKind: String, Codable {
    case word, point, formula
}

enum ModuleKind: String, Codable {
    case french, science
}

struct Keyword: Codable, Hashable {
    let en: String
    let cn: String
}

/// 四门课程共用一种条目结构：法语词、科学知识点、公式都落在这里。
/// 字段为可选，因为词条与知识点的字段本来不同；不做继承层级，避免解码分支。
struct Item: Identifiable, Hashable {
    let id: String
    let kind: ItemKind
    let source: String
    let unit: Int
    let cn: String
    let fr: String?
    let en: String?
    let pos: String?
    let lesson: Int?
    let theme: String?
    let cat: String?
    let example: String?
    let exampleCn: String?
    let defCn: String?
    let defEn: String?
    let expr: String?
    let exprEn: String?
    let formula: String?
    let noteCn: String?
    let noteEn: String?
    let book: String?
    let chapter: String?
    let lcTip: String?
    let keywords: [Keyword]

    var isWord: Bool { kind == .word }
}

struct Verb: Identifiable, Decodable {
    let id: Int
    let name: String
    let cn: String
    let group: String
    let tenses: [String: [String]]
}

struct GrammarUnit: Decodable {
    let unit: Int
    let theme: String?
    let wordCount: Int?
}

struct GrammarSection: Identifiable {
    let lesson: String
    let topic: String
    let points: [String]
    var id: String { lesson + topic }
}

struct LearningModule: Identifiable {
    let id: String
    let name: String
    let kind: ModuleKind
    let code: String
    let colorHex: String
    let points: [Item]
    let formulas: [Item]
    let units: [String]

    var all: [Item] { points + formulas }
}

// MARK: - 原始数据（Data.json）

private struct RawFrench: Decodable {
    struct Source: Decodable {
        let label: String
        let words: [RawWord]
    }
    struct RawWord: Decodable {
        let id: Int
        let fr: String
        let cn: String
        let pos: String?
        let cat: String?
        let unit: Int?
        let lesson: Int?
        let theme: String?
        let example: String?
        let exampleCn: String?
    }
    struct Grammar: Decodable {
        struct Point: Decodable {
            let title: String
            let cn: String
            let unit: Int
        }
        struct Example: Decodable {
            let fr: String
            let cn: String
            let unit: Int
        }
        let units: [GrammarUnit]
        let points: [Point]
        let examples: [Example]
    }
    struct SimpleLesson: Decodable {
        let lesson: Int
        let level: String
        let stage: String
        let theme: String?
        let topic: String
        let points: [String]
    }
    let sources: [String: Source]
    let verbs: [Verb]
    let tenseNames: [String]
    let persons: [String]
    let grammar: GrammarBundle

    struct GrammarBundle: Decodable {
        let enavant: Grammar
        let simple: [SimpleLesson]
    }
}

private struct RawScience: Decodable {
    struct Subject: Decodable {
        struct Unit: Decodable {
            let key: String
            let label: String
            let book: String?
        }
        struct Point: Decodable {
            let id: String
            let unit: String
            let book: String?
            let chapter: String?
            let cn: String
            let en: String
            let defCn: String
            let defEn: String
            let keywords: [Keyword]
            let lcTip: String?
        }
        let units: [Unit]
        let points: [Point]
    }
    struct FormulaUnit: Decodable {
        let key: String
        let label: String
        let subject: String
    }
    struct Formula: Decodable {
        let id: String
        let unit: String
        let cn: String
        let en: String
        let expr: String?
        let exprEn: String?
        let formula: String?
        let noteCn: String?
        let noteEn: String?
        let keywords: [Keyword]
    }
    let bio: Subject
    let chem: Subject
    let formulaUnits: [FormulaUnit]
    let formulas: [Formula]
}

private struct RawData: Decodable {
    let version: String
    let french: RawFrench
    let science: RawScience
}

// MARK: - 课程目录

struct Catalog {
    static let order = ["enavant", "simple", "bio", "chem"]

    let modules: [String: LearningModule]
    let verbs: [Verb]
    let tenseNames: [String]
    let persons: [String]
    let grammarEnavant: [GrammarSection]
    let grammarSimple: [GrammarSection]
    let dataVersion: String

    func items(_ id: String) -> [Item] { modules[id]?.all ?? [] }

    func item(_ id: String) -> Item? {
        for key in Self.order {
            if let hit = modules[key]?.all.first(where: { $0.id == id }) { return hit }
        }
        return nil
    }

    var allItems: [Item] { Self.order.flatMap { items($0) } }

    /// 与 core/engine.js 的 catalog() 一一对应：id 前缀、unit 编号、公式归属都在这里决定。
    static func build(data: Data) throws -> Catalog {
        let raw = try JSONDecoder().decode(RawData.self, from: data)
        var modules: [String: LearningModule] = [:]

        let frenchMeta = ["enavant": ("EA", "#0f8a5a"), "simple": ("CF", "#108d87")]
        for key in ["enavant", "simple"] {
            guard let source = raw.french.sources[key], let meta = frenchMeta[key] else { continue }
            let points = source.words.map { word -> Item in
                Item(
                    id: (key == "enavant" ? "e" : "c") + String(word.id),
                    kind: .word,
                    source: key,
                    unit: word.lesson ?? word.unit ?? 0,
                    cn: word.cn,
                    fr: word.fr,
                    en: nil,
                    pos: word.pos,
                    lesson: word.lesson,
                    theme: word.theme,
                    cat: word.cat,
                    example: word.example,
                    exampleCn: word.exampleCn,
                    defCn: nil, defEn: nil, expr: nil, exprEn: nil, formula: nil,
                    noteCn: nil, noteEn: nil, book: nil, chapter: nil, lcTip: nil,
                    keywords: []
                )
            }
            modules[key] = LearningModule(id: key, name: source.label, kind: .french,
                                          code: meta.0, colorHex: meta.1,
                                          points: points, formulas: [], units: [])
        }

        let scienceMeta = ["bio": ("BI", "#3b83a0", "生物"), "chem": ("CH", "#bf7939", "化学")]
        let subjects = ["bio": raw.science.bio, "chem": raw.science.chem]
        for key in ["bio", "chem"] {
            guard let subject = subjects[key], let meta = scienceMeta[key] else { continue }
            let points = subject.points.map { point in
                Item(
                    id: key + ":" + point.id,
                    kind: .point,
                    source: key,
                    unit: 0,
                    cn: point.cn,
                    fr: nil,
                    en: point.en,
                    pos: nil, lesson: nil, theme: nil, cat: nil,
                    example: nil, exampleCn: nil,
                    defCn: point.defCn, defEn: point.defEn,
                    expr: nil, exprEn: nil, formula: nil,
                    noteCn: nil, noteEn: nil,
                    book: point.book, chapter: point.chapter,
                    lcTip: point.lcTip,
                    keywords: point.keywords
                )
            }
            let keys = raw.science.formulaUnits.filter { $0.subject == key }.map { $0.key }
            let formulas = raw.science.formulas.filter { keys.contains($0.unit) }.map { formula in
                Item(
                    id: key + ":formula:" + formula.id,
                    kind: .formula,
                    source: key,
                    unit: 0,
                    cn: formula.cn,
                    fr: nil,
                    en: formula.en,
                    pos: nil, lesson: nil, theme: nil, cat: nil,
                    example: nil, exampleCn: nil,
                    defCn: nil, defEn: nil,
                    expr: formula.expr, exprEn: formula.exprEn, formula: formula.formula,
                    noteCn: formula.noteCn, noteEn: formula.noteEn,
                    book: nil, chapter: nil, lcTip: nil,
                    keywords: formula.keywords
                )
            }
            modules[key] = LearningModule(id: key, name: meta.2, kind: .science,
                                          code: meta.0, colorHex: meta.1,
                                          points: points, formulas: formulas,
                                          units: subject.units.map { $0.key })
        }

        let grammar = raw.french.grammar
        let enavant = grammar.enavant.units.map { unit in
            GrammarSection(
                lesson: "Unit \(unit.unit)",
                topic: unit.theme ?? "",
                points: grammar.enavant.points.filter { $0.unit == unit.unit }.map { $0.title + "：" + $0.cn }
                    + grammar.enavant.examples.filter { $0.unit == unit.unit }.map { "例句：" + $0.fr + "（" + $0.cn + "）" }
            )
        }
        let simple = grammar.simple.map { lesson in
            GrammarSection(
                lesson: "\(lesson.level) · \(lesson.stage) · 第\(lesson.lesson)课",
                topic: (lesson.theme?.isEmpty == false ? lesson.theme! : lesson.topic),
                points: lesson.points
            )
        }

        return Catalog(modules: modules,
                       verbs: raw.french.verbs,
                       tenseNames: raw.french.tenseNames,
                       persons: raw.french.persons,
                       grammarEnavant: enavant,
                       grammarSimple: simple,
                       dataVersion: raw.version)
    }

    static func loadBundled() -> Catalog {
        guard let url = Bundle.main.url(forResource: "Data", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? build(data: data) else {
            assertionFailure("Data.json 缺失或损坏")
            return Catalog(modules: [:], verbs: [], tenseNames: [], persons: [],
                           grammarEnavant: [], grammarSimple: [], dataVersion: "")
        }
        return catalog
    }
}
