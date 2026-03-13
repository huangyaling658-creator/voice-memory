import Foundation

struct VoiceMemory: Identifiable, Codable {
    let id: UUID
    let createdAt: Date
    let audioFileName: String
    var transcribedText: String
    var polishedText: String
    var tags: [String]

    init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        audioFileName: String,
        transcribedText: String = "",
        polishedText: String = "",
        tags: [String] = []
    ) {
        self.id = id
        self.createdAt = createdAt
        self.audioFileName = audioFileName
        self.transcribedText = transcribedText
        self.polishedText = polishedText
        self.tags = tags
    }

    var audioFileURL: URL {
        StorageService.audioDirectory.appendingPathComponent(audioFileName)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日 HH:mm"
        return formatter.string(from: createdAt)
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: createdAt)
    }

    var shareText: String {
        var text = "🎙️ Voice Memory\n"
        text += "📅 \(formattedDate)\n\n"
        if !polishedText.isEmpty {
            text += "✨ \(polishedText)\n\n"
        }
        if !transcribedText.isEmpty {
            text += "📝 原始转录：\(transcribedText)\n\n"
        }
        if !tags.isEmpty {
            text += tags.map { "#\($0)" }.joined(separator: " ")
        }
        return text
    }
}
