import Foundation

struct NotionService {

    private static let apiVersion = "2022-06-28"
    private static let baseURL = "https://api.notion.com/v1"

    static func syncMemory(_ memory: VoiceMemory) async throws {
        let token = SyncSettingsService.notionToken
        let databaseId = SyncSettingsService.notionDatabaseId

        guard !token.isEmpty, !databaseId.isEmpty else {
            throw SyncError.notConfigured("Notion 未配置")
        }

        let url = URL(string: "\(baseURL)/pages")!

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]
        let dateString = dateFormatter.string(from: memory.createdAt)

        let content = memory.polishedText.isEmpty ? memory.transcribedText : memory.polishedText
        let tagsText = memory.tags.joined(separator: "、")

        var properties: [String: Any] = [
            "内容": [
                "title": [
                    ["text": ["content": content]]
                ]
            ],
            "原文": [
                "rich_text": [
                    ["text": ["content": memory.transcribedText]]
                ]
            ],
            "日期": [
                "date": ["start": dateString]
            ]
        ]

        if !memory.tags.isEmpty {
            properties["标签"] = ["select": ["name": tagsText]]
        }

        let body: [String: Any] = [
            "parent": ["database_id": databaseId],
            "properties": properties
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(apiVersion, forHTTPHeaderField: "Notion-Version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SyncError.syncFailed("网络请求失败")
        }

        if httpResponse.statusCode == 200 || httpResponse.statusCode == 201 {
            return
        }

        let errorBody = String(data: data, encoding: .utf8) ?? "Unknown"

        switch httpResponse.statusCode {
        case 401:
            throw SyncError.syncFailed("Token 无效，请检查 Notion Integration Token")
        case 404:
            throw SyncError.syncFailed("数据库未找到，请检查 Database ID 并确认已授权 Integration")
        case 400:
            if errorBody.contains("property") {
                throw SyncError.syncFailed("数据库属性不匹配，请确认包含「内容」「原文」「标签」「日期」列")
            }
            throw SyncError.syncFailed("请求格式错误: \(errorBody)")
        default:
            throw SyncError.syncFailed("HTTP \(httpResponse.statusCode): \(errorBody)")
        }
    }
}

struct FlomoService {

    static func syncMemory(_ memory: VoiceMemory) async throws {
        let apiUrl = SyncSettingsService.flomoApiUrl

        guard !apiUrl.isEmpty, let url = URL(string: apiUrl) else {
            throw SyncError.notConfigured("Flomo 未配置")
        }

        let text = memory.polishedText.isEmpty ? memory.transcribedText : memory.polishedText
        let tags = memory.tags.map { "#\($0)" }.joined(separator: " ")
        let content = "\(text)\n\n\(tags)"

        let body: [String: String] = ["content": content]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw SyncError.syncFailed("网络请求失败")
        }

        guard httpResponse.statusCode == 200 else {
            let msg = String(data: data, encoding: .utf8) ?? "Unknown"
            throw SyncError.syncFailed("Flomo 同步失败: \(msg)")
        }
    }
}

enum SyncError: LocalizedError {
    case notConfigured(String)
    case syncFailed(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured(let msg): return msg
        case .syncFailed(let msg): return msg
        }
    }
}
