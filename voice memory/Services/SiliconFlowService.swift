import Foundation

struct SiliconFlowService {

    private static var apiKey: String {
        let parts = [
            "sk-pipfkpxaarpy",
            "clfgctzlhedsk",
            "gmuejoaybpvdv",
            "mzhcfitjzj"
        ]
        return parts.joined()
    }
    private static let baseURL = "https://api.siliconflow.cn/v1"
    private static let transcriptionModel = "FunAudioLLM/SenseVoiceSmall"
    private static let chatModel = "Qwen/Qwen2.5-7B-Instruct"

    // MARK: - Audio Transcription

    static func transcribeAudio(fileURL: URL) async throws -> String {
        let url = URL(string: "\(baseURL)/audio/transcriptions")!
        let boundary = UUID().uuidString

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let audioData = try Data(contentsOf: fileURL)
        var body = Data()

        body.appendMultipart(boundary: boundary, name: "model", value: transcriptionModel)
        body.appendMultipart(boundary: boundary, name: "file",
                            fileName: fileURL.lastPathComponent,
                            mimeType: "audio/m4a",
                            data: audioData)

        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw APIError.transcriptionFailed("HTTP \(statusCode): \(String(data: data, encoding: .utf8) ?? "Unknown error")")
        }

        let result = try JSONDecoder().decode(TranscriptionResponse.self, from: data)
        return result.text
    }

    // MARK: - Text Polishing & Tag Generation

    static func polishTextAndGenerateTags(text: String) async throws -> (polished: String, tags: [String]) {
        let url = URL(string: "\(baseURL)/chat/completions")!

        let systemPrompt = """
        你是一个专业的文字编辑助手。用户会给你一段语音转录的文字，请你完成以下两个任务：

        1. **文字润色**：修正转录中的错别字、语法错误，使文本更流畅自然，但保持原意不变。不要过度修改，保持口语化风格即可。
        2. **智能标签**：根据内容，提出3个与该话题相关的思考方向标签。

        请严格按以下 JSON 格式返回（不要包含任何其他文字）：
        {"polished": "润色后的文本", "tags": ["标签1", "标签2", "标签3"]}
        """

        let requestBody: [String: Any] = [
            "model": chatModel,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": text]
            ],
            "temperature": 0.7,
            "max_tokens": 2048
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw APIError.polishFailed("HTTP \(statusCode): \(String(data: data, encoding: .utf8) ?? "Unknown error")")
        }

        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chatResponse.choices.first?.message.content else {
            throw APIError.polishFailed("No content in response")
        }

        return parsePolishResponse(content)
    }

    // MARK: - Daily Summary

    static func generateDailySummary(memories: [VoiceMemory]) async throws -> String {
        let url = URL(string: "\(baseURL)/chat/completions")!

        let memoriesText = memories.enumerated().map { index, memory in
            let text = memory.polishedText.isEmpty ? memory.transcribedText : memory.polishedText
            return "【\(index + 1)】\(memory.formattedTime)\n\(text)"
        }.joined(separator: "\n\n")

        let systemPrompt = """
        你是一个擅长总结的AI助手。用户会给你今天记录的多条语音笔记，请你帮忙生成一份今日思考总结。

        要求：
        1. 提炼今日记录的核心主题和关键想法
        2. 发现不同记录之间的联系
        3. 给出简短的行动建议
        4. 总结控制在300字以内

        格式要求（非常重要）：
        - 必须使用纯文本格式，禁止使用任何Markdown语法
        - 不要使用 #、##、###、**、*、- 等Markdown符号
        - 用「」或直接换行来组织内容结构
        - 用数字序号（1. 2. 3.）来列举要点
        """

        let requestBody: [String: Any] = [
            "model": chatModel,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": "以下是我今天的录音笔记：\n\n\(memoriesText)"]
            ],
            "temperature": 0.7,
            "max_tokens": 1024
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw APIError.summaryFailed("HTTP \(statusCode)")
        }

        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
        return chatResponse.choices.first?.message.content ?? "无法生成总结"
    }

    // MARK: - Helpers

    private static func parsePolishResponse(_ content: String) -> (polished: String, tags: [String]) {
        var jsonString = content.trimmingCharacters(in: .whitespacesAndNewlines)

        if jsonString.hasPrefix("```json") {
            jsonString = String(jsonString.dropFirst(7))
        } else if jsonString.hasPrefix("```") {
            jsonString = String(jsonString.dropFirst(3))
        }
        if jsonString.hasSuffix("```") {
            jsonString = String(jsonString.dropLast(3))
        }
        jsonString = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)

        if let data = jsonString.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let polished = json["polished"] as? String ?? content
            let tags = json["tags"] as? [String] ?? []
            return (polished, tags)
        }

        return (content, [])
    }
}

// MARK: - API Models

private struct TranscriptionResponse: Codable {
    let text: String
}

private struct ChatResponse: Codable {
    let choices: [Choice]

    struct Choice: Codable {
        let message: Message
    }

    struct Message: Codable {
        let content: String?
    }
}

// MARK: - Error

enum APIError: LocalizedError {
    case transcriptionFailed(String)
    case polishFailed(String)
    case summaryFailed(String)

    var errorDescription: String? {
        switch self {
        case .transcriptionFailed(let msg): return "语音转文字失败: \(msg)"
        case .polishFailed(let msg): return "文字润色失败: \(msg)"
        case .summaryFailed(let msg): return "生成总结失败: \(msg)"
        }
    }
}

// MARK: - Data Extension

extension Data {
    mutating func appendMultipart(boundary: String, name: String, value: String) {
        append("--\(boundary)\r\n".data(using: .utf8)!)
        append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
        append("\(value)\r\n".data(using: .utf8)!)
    }

    mutating func appendMultipart(boundary: String, name: String, fileName: String, mimeType: String, data: Data) {
        append("--\(boundary)\r\n".data(using: .utf8)!)
        append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        append(data)
        append("\r\n".data(using: .utf8)!)
    }
}
