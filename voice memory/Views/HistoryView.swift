import SwiftUI

struct HistoryView: View {
    @Bindable var viewModel: VoiceMemoryViewModel
    @State private var selectedMemory: VoiceMemory?
    @State private var searchText = ""
    @State private var isSearching = false

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.memories.isEmpty {
                    emptyState
                } else {
                    memoryList
                }
            }
            .navigationTitle("历史记录")
            .searchable(text: $searchText, isPresented: $isSearching, prompt: "搜索录音内容、标签...")
            .background(
                LinearGradient(
                    colors: [Color(.systemBackground), Color(red: 0.95, green: 0.93, blue: 1.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .sheet(item: $selectedMemory) { memory in
                MemoryDetailView(memory: memory, viewModel: viewModel)
                    .presentationDragIndicator(.visible)
                    .syncResultAlert(viewModel: viewModel)
            }
            .syncResultAlert(viewModel: viewModel)
        }
        .onAppear {
            viewModel.loadMemories()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 50))
                .foregroundStyle(.quaternary)
            Text("还没有录音记录")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
            Text("去首页录制你的第一条语音吧")
                .font(.caption)
                .foregroundStyle(.quaternary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var memoryList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if !searchText.isEmpty && filteredMemories.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.title)
                            .foregroundStyle(.quaternary)
                        Text("没有找到相关记录")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.top, 60)
                } else {
                    ForEach(groupedFilteredMemories, id: \.key) { dateString, items in
                        Section {
                            ForEach(items) { memory in
                                HistoryCardView(memory: memory, viewModel: viewModel, searchText: searchText) {
                                    selectedMemory = memory
                                }
                                .contextMenu {
                                    Button {
                                        selectedMemory = memory
                                    } label: {
                                        Label("分享卡片", systemImage: "square.and.arrow.up")
                                    }
                                    if SyncSettingsService.isNotionConfigured {
                                        Button {
                                            viewModel.syncMemory(memory, to: .notion)
                                        } label: {
                                            Label("同步到 Notion", systemImage: "doc.text")
                                        }
                                    }
                                    if SyncSettingsService.isFlomoConfigured {
                                        Button {
                                            viewModel.syncMemory(memory, to: .flomo)
                                        } label: {
                                            Label("同步到 Flomo", systemImage: "leaf.fill")
                                        }
                                    }
                                    Divider()
                                    Button(role: .destructive) {
                                        withAnimation {
                                            viewModel.deleteMemory(memory)
                                        }
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                            }
                        } header: {
                            HStack {
                                Text(dateString)
                                    .font(.footnote)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.secondary)
                                Spacer()
                            }
                            .padding(.top, 4)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private var filteredMemories: [VoiceMemory] {
        guard !searchText.isEmpty else { return viewModel.memories }
        let query = searchText.lowercased()
        return viewModel.memories.filter { memory in
            memory.transcribedText.lowercased().contains(query) ||
            memory.polishedText.lowercased().contains(query) ||
            memory.tags.contains { $0.lowercased().contains(query) }
        }
    }

    private var groupedFilteredMemories: [(key: String, value: [VoiceMemory])] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")

        let grouped = Dictionary(grouping: filteredMemories) { memory -> String in
            if calendar.isDateInToday(memory.createdAt) {
                return "今天"
            } else if calendar.isDateInYesterday(memory.createdAt) {
                return "昨天"
            } else {
                formatter.dateFormat = "M月d日 EEEE"
                return formatter.string(from: memory.createdAt)
            }
        }

        return grouped.sorted { lhs, rhs in
            let lhsDate = lhs.value.first?.createdAt ?? .distantPast
            let rhsDate = rhs.value.first?.createdAt ?? .distantPast
            return lhsDate > rhsDate
        }
    }
}

// MARK: - Search Highlight Helper

func highlightedText(_ text: String, highlight: String) -> AttributedString {
    var attributed = AttributedString(text)
    guard !highlight.isEmpty else { return attributed }

    let lowercasedText = text.lowercased()
    let lowercasedQuery = highlight.lowercased()
    var searchStart = lowercasedText.startIndex

    while let range = lowercasedText.range(of: lowercasedQuery, range: searchStart..<lowercasedText.endIndex) {
        let attrStart = AttributedString.Index(range.lowerBound, within: attributed)!
        let attrEnd = AttributedString.Index(range.upperBound, within: attributed)!
        attributed[attrStart..<attrEnd].foregroundColor = Color(red: 0.4, green: 0.3, blue: 0.9)
        attributed[attrStart..<attrEnd].backgroundColor = Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.12)
        attributed[attrStart..<attrEnd].font = .subheadline.bold()
        searchStart = range.upperBound
    }

    return attributed
}

// MARK: - History Card (Single Column)

struct HistoryCardView: View {
    let memory: VoiceMemory
    @Bindable var viewModel: VoiceMemoryViewModel
    var searchText: String = ""
    let onTap: () -> Void

    private var isPlaying: Bool {
        viewModel.player.currentPlayingId == memory.id && viewModel.player.isPlaying
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(memory.formattedTime)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.quaternary)
                }

                Text(highlightedText(displayText, highlight: searchText))
                    .font(.subheadline)
                    .lineLimit(3)
                    .lineSpacing(4)
                    .multilineTextAlignment(.leading)

                if !memory.tags.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(memory.tags, id: \.self) { tag in
                            let tagMatches = !searchText.isEmpty && tag.lowercased().contains(searchText.lowercased())
                            Text("#\(tag)")
                                .font(.caption2)
                                .fontWeight(.medium)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(Color(red: 0.4, green: 0.3, blue: 0.9).opacity(tagMatches ? 0.25 : 0.08))
                                )
                                .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .contentShape(Rectangle())
            .onTapGesture { onTap() }

            Divider().padding(.horizontal, 12)

            HStack(spacing: 8) {
                Button {
                    viewModel.togglePlayback(for: memory)
                } label: {
                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                }
                .buttonStyle(.plain)

                MiniWaveformView(progress: isPlaying ? viewModel.player.progress : 0)
                    .frame(height: 20)

                if isPlaying {
                    Text(AudioPlayerService.formatDuration(viewModel.player.duration * (1 - viewModel.player.progress)))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.08), lineWidth: 1)
        )
    }

    private var displayText: String {
        if !memory.transcribedText.isEmpty {
            return memory.transcribedText
        }
        return "录音处理中..."
    }
}

// MARK: - Memory Detail

struct MemoryDetailView: View {
    let memory: VoiceMemory
    @Bindable var viewModel: VoiceMemoryViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showShareCard = false

    private var isPlaying: Bool {
        viewModel.player.currentPlayingId == memory.id && viewModel.player.isPlaying
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    audioSection
                    if !memory.transcribedText.isEmpty {
                        contentSection(title: "语音转文字", icon: "text.quote", content: memory.transcribedText, color: .orange)
                    }
                    if !memory.polishedText.isEmpty {
                        contentSection(title: "AI 润色", icon: "sparkles", content: memory.polishedText, color: Color(red: 0.4, green: 0.3, blue: 0.9))
                    }
                    tagsSection
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(memory.formattedDate)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showShareCard = true } label: {
                            Label("分享卡片", systemImage: "square.and.arrow.up")
                        }
                        if SyncSettingsService.isNotionConfigured {
                            Button {
                                viewModel.syncMemory(memory, to: .notion)
                            } label: {
                                Label("同步到 Notion", systemImage: "doc.text")
                            }
                        }
                        if SyncSettingsService.isFlomoConfigured {
                            Button {
                                viewModel.syncMemory(memory, to: .flomo)
                            } label: {
                                Label("同步到 Flomo", systemImage: "leaf.fill")
                            }
                        }
                        Divider()
                        Button(role: .destructive) {
                            viewModel.deleteMemory(memory)
                            dismiss()
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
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
    }

    private var audioSection: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.togglePlayback(for: memory)
            } label: {
                Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
            }
            .buttonStyle(.plain)

            MiniWaveformView(progress: isPlaying ? viewModel.player.progress : 0)
                .frame(height: 32)

            if isPlaying {
                Text(AudioPlayerService.formatDuration(viewModel.player.duration * (1 - viewModel.player.progress)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(.ultraThinMaterial))
    }

    private func contentSection(title: String, icon: String, content: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.caption).foregroundStyle(color)
                Text(title).font(.caption).fontWeight(.semibold).foregroundStyle(color)
            }
            Text(content).font(.body).lineSpacing(5).foregroundStyle(.primary).textSelection(.enabled)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(color.opacity(0.06)))
    }

    private var tagsSection: some View {
        Group {
            if !memory.tags.isEmpty {
                HStack(spacing: 8) {
                    ForEach(memory.tags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.subheadline).fontWeight(.medium)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Capsule().fill(Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.1)))
                            .foregroundStyle(Color(red: 0.4, green: 0.3, blue: 0.9))
                    }
                    Spacer()
                }
            }
        }
    }
}
