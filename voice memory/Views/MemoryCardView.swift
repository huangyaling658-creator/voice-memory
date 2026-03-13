import SwiftUI

struct MemoryCardView: View {
    let memory: VoiceMemory
    @Bindable var viewModel: VoiceMemoryViewModel
    var isExpanded: Bool = false

    @State private var showAllSections = false
    @State private var showShareCard = false

    private var expanded: Bool { isExpanded || showAllSections }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerRow
            Divider().padding(.vertical, 10)
            audioPlayerRow
            if expanded {
                expandedContent
            }
            tagsRow
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.1), lineWidth: 1)
        )
        .onTapGesture {
            if !isExpanded {
                withAnimation(.spring(duration: 0.3)) {
                    showAllSections.toggle()
                }
            }
        }
        .sheet(isPresented: $showShareCard) {
            ShareCardView(
                text: memory.polishedText.isEmpty ? memory.transcribedText : memory.polishedText,
                tags: memory.tags,
                date: memory.formattedDate
            )
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack {
            Text(memory.formattedDate)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Menu {
                Button { showShareCard = true } label: {
                    Label("分享卡片", systemImage: "square.and.arrow.up")
                }
                if SyncSettingsService.isNotionConfigured {
                    Button { viewModel.syncMemory(memory, to: .notion) } label: {
                        Label("同步到 Notion", systemImage: "doc.text")
                    }
                }
                if SyncSettingsService.isFlomoConfigured {
                    Button { viewModel.syncMemory(memory, to: .flomo) } label: {
                        Label("同步到 Flomo", systemImage: "leaf.fill")
                    }
                }
                Divider()
                Button(role: .destructive) {
                    viewModel.deleteMemory(memory)
                } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 30)
            }
        }
    }

    // MARK: - Audio Player

    private var audioPlayerRow: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.togglePlayback(for: memory)
            } label: {
                Image(systemName: isCurrentlyPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
            }
            .buttonStyle(.plain)

            MiniWaveformView(progress: isCurrentlyPlaying ? viewModel.player.progress : 0)
                .frame(height: 30)

            if isCurrentlyPlaying {
                Text(AudioPlayerService.formatDuration(viewModel.player.duration * (1 - viewModel.player.progress)))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Expanded Content

    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !memory.transcribedText.isEmpty {
                sectionView(title: "语音转文字", icon: "text.quote", content: memory.transcribedText, color: .orange)
            }

            if !memory.polishedText.isEmpty {
                sectionView(title: "AI 润色", icon: "sparkles", content: memory.polishedText, color: Color(red: 0.4, green: 0.3, blue: 0.9))
            }
        }
        .padding(.top, 8)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func sectionView(title: String, icon: String, content: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(color)
            }

            Text(content)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(4)
                .textSelection(.enabled)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.06))
        )
    }

    // MARK: - Tags

    private var tagsRow: some View {
        Group {
            if !memory.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(memory.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption)
                                .fontWeight(.medium)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.1))
                                )
                                .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                        }
                    }
                }
                .padding(.top, 10)
            }
        }
    }

    private var isCurrentlyPlaying: Bool {
        viewModel.player.currentPlayingId == memory.id && viewModel.player.isPlaying
    }
}
