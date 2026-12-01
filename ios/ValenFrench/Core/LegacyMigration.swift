import Foundation

/// 旧版本写在 UserDefaults 里的记忆记录（秒级时间戳）迁到新档案。
/// 只迁一次，只迁到 Bella，且不覆盖已有记录。
enum LegacyMigration {
    struct Raw {
        var french: [String: [String: Double]] = [:]
        var science: [String: [String: Double]] = [:]
        var verbMemory: [String: [String: Double]] = [:]

        var isEmpty: Bool { french.isEmpty && science.isEmpty && verbMemory.isEmpty }
    }

    static let keys = ["french_memory_v2", "science_memory_v1", "french_verb_memory_v1"]

    static func load(from defaults: UserDefaults = .standard) -> Raw {
        var raw = Raw()
        func decode(_ key: String) -> [String: [String: Double]] {
            guard let data = defaults.data(forKey: key),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: [String: Any]] else { return [:] }
            var out: [String: [String: Double]] = [:]
            for (id, fields) in object {
                var numbers: [String: Double] = [:]
                for (field, value) in fields {
                    if let number = value as? Double { numbers[field] = number }
                    else if let number = value as? Int { numbers[field] = Double(number) }
                }
                out[id] = numbers
            }
            return out
        }
        raw.french = decode(keys[0])
        raw.science = decode(keys[1])
        raw.verbMemory = decode(keys[2])
        return raw
    }

    static func apply(_ raw: Raw, to profile: inout Profile, catalog: Catalog) {
        guard !raw.isEmpty else { return }

        let frenchIds = Set(Catalog.order
            .filter { catalog.modules[$0]?.kind == .french }
            .flatMap { catalog.items($0).map { $0.id } })
        for (id, fields) in raw.french where frenchIds.contains(id) && profile.memory[id] == nil {
            if let record = record(fields) { profile.memory[id] = record }
        }

        // 旧数据里公式用 "f"+rawId，知识点用 sourceId；这里换回课程内 id。
        var scienceIds: [String: String] = [:]
        for course in ["bio", "chem"] {
            for item in catalog.items(course) {
                if let rawId = item.id.split(separator: ":").last {
                    scienceIds[item.kind == .formula ? "f" + rawId : String(rawId)] = item.id
                }
            }
        }
        for (id, fields) in raw.science {
            guard let mapped = scienceIds[id], profile.memory[mapped] == nil, let record = record(fields) else { continue }
            profile.memory[mapped] = record
        }

        for (id, fields) in raw.verbMemory where profile.verbMemory[id] == nil {
            if let record = record(fields) { profile.verbMemory[id] = record }
        }
    }

    /// 旧数据的时间是秒，新记录统一用毫秒。
    private static func record(_ fields: [String: Double]) -> MemoryRecord? {
        guard let stage = fields["stage"], (0 ... 7).contains(Int(stage)) else { return nil }
        let lastReview = (fields["lastReview"] ?? 0) * 1000
        let dueAt = (fields["dueAt"] ?? 0) * 1000
        return MemoryRecord(stage: Int(stage), lastReview: lastReview, dueAt: dueAt)
    }
}
