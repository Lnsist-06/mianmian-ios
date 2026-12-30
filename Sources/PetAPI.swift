import Foundation

// MARK: - 服务器地址（保存在 UserDefaults，设置页可改）

enum ServerStore {
    static let key = "serverBase"
    static let fallback = "http://192.168.117.237:8089"

    static var base: String {
        get {
            var v = UserDefaults.standard.string(forKey: key) ?? fallback
            v = v.trimmingCharacters(in: .whitespacesAndNewlines)
            if v.hasSuffix("/") { v.removeLast() }
            return v
        }
        set {
            var v = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if v.hasSuffix("/") { v.removeLast() }
            UserDefaults.standard.set(v, forKey: key)
        }
    }
}

// MARK: - 错误

enum PetAPIError: LocalizedError {
    case badURL
    case http(Int)
    case invalidResponse
    case badBody
    case empty

    var errorDescription: String? {
        switch self {
        case .badURL:  return "服务器地址填得不对"
        case .http(let code): return "服务器返回 \(code)"
        case .invalidResponse: return "服务器返回了无效响应"
        case .badBody: return "返回内容看不懂"
        case .empty:   return "她一时没接上话"
        }
    }
}

// MARK: - 数据结构

struct ChatReply {
    var text: String
    var actions: [String]
}

struct PetActivity {
    var act: String   // idle / sleep / phone / music
    var sub: String   // 睡觉 / 刷手机中 / 一起听

    var pretty: String {
        switch act {
        case "sleep": return sub.isEmpty ? "睡着了" : sub
        case "phone": return sub.isEmpty ? "在刷手机" : sub
        case "music": return sub.isEmpty ? "在听歌" : sub
        default:      return sub.isEmpty ? "在发呆" : sub
        }
    }

    var emoji: String {
        switch act {
        case "sleep": return "😴"
        case "phone": return "📱"
        case "music": return "🎧"
        default:      return "🍃"
        }
    }
}

// MARK: - 接口

enum PetAPI {

    private static func request(_ path: String, method: String = "GET", body: [String: Any]? = nil, timeout: TimeInterval = 60, base: String? = nil) throws -> URLRequest {
        var normalizedBase = (base ?? ServerStore.base).trimmingCharacters(in: .whitespacesAndNewlines)
        while normalizedBase.hasSuffix("/") { normalizedBase.removeLast() }
        guard let url = URL(string: normalizedBase + path),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              url.host != nil else {
            throw PetAPIError.badURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = timeout
        if let body = body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        return req
    }

    private static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw PetAPIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw PetAPIError.http(http.statusCode)
        }
    }

    private static func dict(_ data: Data) throws -> [String: Any] {
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PetAPIError.badBody
        }
        return obj
    }

    /// 发一句话给她
    static func chat(_ message: String) async throws -> ChatReply {
        let req = try request("/api/chat", method: "POST",
                              body: ["message": message, "channel": "iphone"],
                              timeout: 120)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validate(resp)
        let obj = try dict(data)
        let text = (obj["cleanReply"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (obj["reply"] as? String)
            ?? ""
        if text.isEmpty { throw PetAPIError.empty }
        let actions = (obj["actions"] as? [Any])?.compactMap { $0 as? String } ?? []
        return ChatReply(text: text, actions: actions)
    }

    /// 她在电脑上正干嘛
    static func activity(base: String = ServerStore.base) async throws -> PetActivity {
        let req = try request("/api/pet-activity", timeout: 8, base: base)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validate(resp)
        let obj = try dict(data)
        return PetActivity(act: (obj["act"] as? String) ?? "idle",
                           sub: (obj["sub"] as? String) ?? "")
    }

    /// 她的名字与状态
    static func profile(base: String = ServerStore.base) async throws -> (name: String, relation: Double) {
        let req = try request("/api/state", timeout: 12, base: base)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validate(resp)
        let obj = try dict(data)
        let name = (obj["name"] as? String) ?? "绵绵"
        var relation: Double = 0
        if let r = obj["relation"] as? [String: Any] {
            if let v = r["affinity"] as? Double { relation = v }
            else if let v = r["affinity"] as? Int { relation = Double(v) }
        }
        return (name, relation)
    }

    /// 让她把这句话念出来：先合成，再拿到能下载的音频地址
    static func ttsURL(_ text: String) async throws -> URL? {
        let req = try request("/api/tts", method: "POST", body: ["text": text], timeout: 150)
        let (data, resp) = try await URLSession.shared.data(for: req)
        try validate(resp)
        let obj = try dict(data)
        guard (obj["ok"] as? Bool) == true, let file = obj["file"] as? String else { return nil }
        let name = (file as NSString).lastPathComponent
        guard !name.isEmpty else { return nil }
        let engine = (obj["engine"] as? String) ?? "breeze"
        let dir: String
        switch engine {
        case "gptsovits": dir = "gsv"
        case "cloud":     dir = "cloud"
        case "legacy":    dir = "legacy"
        default:          dir = "breeze"
        }
        guard let safe = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return URL(string: ServerStore.base + "/api/voice/" + dir + "/" + safe)
    }

    /// 连一下试试
    static func ping() async throws -> Bool {
        _ = try await activity()
        return true
    }
}
