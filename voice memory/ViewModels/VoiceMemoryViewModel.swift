import SwiftUI
import AVFoundation

@Observable
final class VoiceMemoryViewModel {

    var memories: [VoiceMemory] = []
    var isRecording = false
    var isProcessing = false
    var processingStage: ProcessingStage = .idle
    var latestMemory: VoiceMemory?
    var errorMessage: String?
    var showError = false
    var dailySummary: String?
    var isGeneratingSummary = false
    var showDailySummary = false

    var syncResultMessage: String = ""
    var syncResultSuccess = false
    var showSyncResult = false
    var isSyncing = false

    let recorder = AudioRecorderService()
    let player = AudioPlayerService()

    private var currentRecordingURL: URL?

    enum ProcessingStage: String {
        case idle = ""
        case transcribing = "正在转录语音..."
        case polishing = "AI 正在润色文字..."
        case tagging = "正在生成标签..."
        case done = "处理完成"
    }

    init() {
        loadMemories()
    }

    // MARK: - Recording

    func toggleRecording() {
        if isRecording { stopRecording() } else { startRecording() }
    }

    func startRecording() {
        do {
            currentRecordingURL = try recorder.startRecording()
            isRecording = true
        } catch {
            showErrorMessage("录音启动失败: \(error.localizedDescription)")
        }
    }

    func stopRecording() {
        guard let url = recorder.stopRecording() else { return }
        isRecording = false
        currentRecordingURL = url
        processRecording(url: url)
    }

    // MARK: - Processing Pipeline

    private func processRecording(url: URL) {
        isProcessing = true
        processingStage = .transcribing

        let fileName = url.lastPathComponent
        var memory = VoiceMemory(audioFileName: fileName)
        StorageService.addMemory(memory)
        latestMemory = memory
        loadMemories()

        Task {
            do {
                let transcribed = try await SiliconFlowService.transcribeAudio(fileURL: url)
                memory.transcribedText = transcribed
                StorageService.updateMemory(memory)
                latestMemory = memory
                loadMemories()

                processingStage = .polishing
                let (polished, tags) = try await SiliconFlowService.polishTextAndGenerateTags(text: transcribed)
                memory.polishedText = polished
                memory.tags = tags
                StorageService.updateMemory(memory)
                latestMemory = memory
                loadMemories()

                processingStage = .done
                try? await Task.sleep(for: .seconds(1))
                processingStage = .idle
                isProcessing = false
            } catch {
                showErrorMessage(error.localizedDescription)
                isProcessing = false
                processingStage = .idle
            }
        }
    }

    // MARK: - Playback

    func togglePlayback(for memory: VoiceMemory) {
        do {
            try player.togglePlayback(url: memory.audioFileURL, id: memory.id)
        } catch {
            showErrorMessage("播放失败: \(error.localizedDescription)")
        }
    }

    // MARK: - Sync

    func syncMemory(_ memory: VoiceMemory, to target: SyncTarget) {
        isSyncing = true
        Task {
            do {
                switch target {
                case .notion:
                    try await NotionService.syncMemory(memory)
                case .flomo:
                    try await FlomoService.syncMemory(memory)
                }
                isSyncing = false
                syncResultSuccess = true
                syncResultMessage = "已成功同步到 \(target.name)"
                showSyncResult = true
            } catch {
                isSyncing = false
                syncResultSuccess = false
                syncResultMessage = error.localizedDescription
                showSyncResult = true
            }
        }
    }

    // MARK: - Daily Summary

    func generateDailySummary() {
        let todayMemories = StorageService.todayMemories()
        guard !todayMemories.isEmpty else {
            showErrorMessage("今天还没有录音记录")
            return
        }

        isGeneratingSummary = true
        Task {
            do {
                let summary = try await SiliconFlowService.generateDailySummary(memories: todayMemories)
                dailySummary = summary
                showDailySummary = true
                isGeneratingSummary = false
            } catch {
                showErrorMessage("生成总结失败: \(error.localizedDescription)")
                isGeneratingSummary = false
            }
        }
    }

    // MARK: - Data

    func loadMemories() {
        memories = StorageService.loadMemories()
    }

    func deleteMemory(_ memory: VoiceMemory) {
        player.stop()
        StorageService.deleteMemory(memory)
        loadMemories()
    }

    func requestMicrophonePermission() {
        AVAudioApplication.requestRecordPermission { granted in
            if !granted {
                Task { @MainActor in
                    self.showErrorMessage("请在设置中允许麦克风权限")
                }
            }
        }
    }

    // MARK: - Error

    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
    }
}
