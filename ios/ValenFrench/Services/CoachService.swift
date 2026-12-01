import Foundation
import Security

/// 学习评估请求：走设置里的代理地址，Key 只存 Keychain。
enum CoachService {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    static func configured() -> Bool { !LearningKeychain.get().isEmpty }

    static func saveToken(_ token: String) { LearningKeychain.set(token) }

    static func evaluate(base: String, model: String, summary: [String: Any]) async throws -> String {
        let key = LearningKeychain.get()
        guard !key.isEmpty else { throw Failure(message: "请先在设置里填写代理访问令牌") }
        guard let url = URL(string: base.hasSuffix("/") ? base + "chat/completions" : base + "/chat/completions"),
              url.scheme == "https" else {
            throw Failure(message: "代理地址需要是 https 开头的完整地址")
        }

        let body: [String: Any] = [
            "model": model,
            "temperature": 0.3,
            "messages": [
                ["role": "system", "content": "你是学习教练。基于给定的学习记录，用中文给出不超过 120 字的评估与下一步建议，不要编造记录里没有的数据。"],
                ["role": "user", "content": jsonString(summary)],
            ],
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw Failure(message: "模型代理没有返回有效响应") }
        guard (200 ..< 300).contains(http.statusCode) else {
            throw Failure(message: "模型代理返回 \(http.statusCode)")
        }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = object["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw Failure(message: "无法解析模型返回内容")
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func jsonString(_ value: Any) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: value),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }
}

enum LearningKeychain {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "BellaValenLearning",
         kSecAttrAccount as String: "model-api-key"]
    }

    static func get() -> String {
        var lookup = query
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    @discardableResult
    static func set(_ value: String) -> Bool {
        if value.isEmpty {
            let status = SecItemDelete(query as CFDictionary)
            return status == errSecSuccess || status == errSecItemNotFound
        }
        let data = Data(value.utf8)
        let updated = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if updated == errSecSuccess { return true }
        guard updated == errSecItemNotFound else { return false }
        var insert = query
        insert[kSecValueData as String] = data
        insert[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(insert as CFDictionary, nil) == errSecSuccess
    }
}
