import Foundation

// MARK: - 直连大模型的配置（不走电脑，手机自己聊）

enum RemoteStore {
    static let kEnabled = "remoteEnabled"
    static let kBase    = "remoteBase"
    static let kModel   = "remoteModel"

    static var enabled: Bool {
        get { UserDefaults.standard.bool(forKey: kEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: kEnabled) }
    }

    static var base: String {
        get { UserDefaults.standard.string(forKey: kBase) ?? "https://api.openai.com/v1" }
        set { UserDefaults.standard.set(newValue, forKey: kBase) }
    }

    static var model: String {
        get { UserDefaults.standard.string(forKey: kModel) ?? "gpt-4o-mini" }
        set { UserDefaults.standard.set(newValue, forKey: kModel) }
    }

    static func loadKey() throws -> String {
        if let key = try APIKeyStore.load() {
            UserDefaults.standard.removeObject(forKey: "remoteKey")
            return key
        }

        let legacyKey = (UserDefaults.standard.string(forKey: "remoteKey") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !legacyKey.isEmpty else { return "" }
        try APIKeyStore.save(legacyKey)
        UserDefaults.standard.removeObject(forKey: "remoteKey")
        return legacyKey
    }

    static func saveKey(_ value: String) throws {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.isEmpty {
            try APIKeyStore.delete()
        } else {
            try APIKeyStore.save(key)
        }
        UserDefaults.standard.removeObject(forKey: "remoteKey")
    }
}

struct ChatContextMessage {
    enum Role: String {
        case user
        case assistant
    }

    let role: Role
    let content: String
}

// MARK: - OpenAI 兼容接口

enum RemoteAPI {
    /// 走 API 时的人设（没连电脑就用这段，短一点，别抢 PC 那边的完整人设）
    static let systemPrompt = """
    你是「绵绵」，一个住在主人电脑里的女孩子，现在通过手机陪着他。
    说话口语化、简短、有点黏人，一次一到三句，不要分点、不要标题、不要Markdown。
    不用敬语，不自称助手或 AI。
    """

    private enum ConfigurationError: LocalizedError {
        case missingAPIKey
        case missingModel

        var errorDescription: String? {
            switch self {
            case .missingAPIKey: return "请在设置中填写 API Key"
            case .missingModel: return "请在设置中填写模型名称"
            }
        }
    }

    static func chat(_ text: String, history: [ChatContextMessage] = []) async throws -> String {
        try await chat(
            text,
            history: history,
            base: RemoteStore.base,
            key: try RemoteStore.loadKey(),
            model: RemoteStore.model
        )
    }

    private static func chat(_ text: String, history: [ChatContextMessage] = [], base: String, key: String, model: String) async throws -> String {
        let apiKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !apiKey.isEmpty else { throw ConfigurationError.missingAPIKey }
        let modelName = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !modelName.isEmpty else { throw ConfigurationError.missingModel }

        var base = base.trimmingCharacters(in: .whitespacesAndNewlines)
        while base.hasSuffix("/") { base.removeLast() }
        let full = base.hasSuffix("/chat/completions") ? base : base + "/chat/completions"
        guard let url = URL(string: full),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            throw PetAPIError.badURL
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 90
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        var messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt]
        ]
        messages += history.map { ["role": $0.role.rawValue, "content": $0.content] }
        messages.append(["role": "user", "content": text])

        let payload: [String: Any] = [
            "model": modelName,
            "messages": messages,
            "temperature": 0.85,
            "max_tokens": 400
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw PetAPIError.invalidResponse
        }
        if !(200..<300).contains(http.statusCode) {
            if let raw = try? JSONSerialization.jsonObject(with: data),
               let obj = raw as? [String: Any],
               let err = obj["error"] as? [String: Any],
               let msg = err["message"] as? String {
                throw NSError(domain: "remote", code: http.statusCode,
                              userInfo: [NSLocalizedDescriptionKey: msg])
            }
            throw PetAPIError.http(http.statusCode)
        }

        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PetAPIError.badBody
        }
        guard let choices = obj["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw PetAPIError.badBody
        }
        let out = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if out.isEmpty { throw PetAPIError.empty }
        return out
    }

    /// 设置页点「试一句」
    @discardableResult
    static func test(base: String, key: String, model: String) async throws -> String {
        try await chat("在吗", base: base, key: key, model: model)
    }
}
