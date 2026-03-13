import Foundation

struct StorageService {

    private static let memoriesFileName = "voice_memories.json"

    static var audioDirectory: URL {
        let dir = documentsDirectory.appendingPathComponent("Recordings")
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private static var memoriesFileURL: URL {
        documentsDirectory.appendingPathComponent(memoriesFileName)
    }

    // MARK: - CRUD

    static func loadMemories() -> [VoiceMemory] {
        guard FileManager.default.fileExists(atPath: memoriesFileURL.path),
              let data = try? Data(contentsOf: memoriesFileURL) else {
            return []
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([VoiceMemory].self, from: data)) ?? []
    }

    static func saveMemories(_ memories: [VoiceMemory]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(memories) else { return }
        try? data.write(to: memoriesFileURL)
    }

    static func addMemory(_ memory: VoiceMemory) {
        var memories = loadMemories()
        memories.insert(memory, at: 0)
        saveMemories(memories)
    }

    static func updateMemory(_ memory: VoiceMemory) {
        var memories = loadMemories()
        if let index = memories.firstIndex(where: { $0.id == memory.id }) {
            memories[index] = memory
            saveMemories(memories)
        }
    }

    static func deleteMemory(_ memory: VoiceMemory) {
        var memories = loadMemories()
        memories.removeAll { $0.id == memory.id }
        saveMemories(memories)
        try? FileManager.default.removeItem(at: memory.audioFileURL)
    }

    static func todayMemories() -> [VoiceMemory] {
        let calendar = Calendar.current
        return loadMemories().filter { calendar.isDateInToday($0.createdAt) }
    }
}
