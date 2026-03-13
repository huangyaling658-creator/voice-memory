import SwiftUI

struct ProfileView: View {
    @State private var notionToken = SyncSettingsService.notionToken
    @State private var notionDatabaseId = SyncSettingsService.notionDatabaseId
    @State private var flomoApiUrl = SyncSettingsService.flomoApiUrl
    @State private var selectedPlatform: SyncPlatform?

    var body: some View {
        NavigationStack {
            List {
                syncSection
                aboutSection
            }
            .navigationTitle("我的")
            .sheet(item: $selectedPlatform) { platform in
                syncSetupView(for: platform)
            }
        }
    }

    // MARK: - Sync Section

    private var syncSection: some View {
        Section {
            ForEach(SyncPlatform.allCases) { platform in
                SyncPlatformRow(platform: platform, isConfigured: isConfigured(platform)) {
                    selectedPlatform = platform
                }
            }
        } header: {
            Text("笔记同步")
        } footer: {
            Text("将录音内容自动同步到你常用的笔记工具")
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        Section {
            HStack {
                Text("版本")
                Spacer()
                Text("1.0.0").foregroundStyle(.secondary)
            }
            HStack {
                Text("录音存储")
                Spacer()
                Text(storageSize).foregroundStyle(.secondary)
            }
        } header: {
            Text("关于")
        }
    }

    // MARK: - Setup Views

    @ViewBuilder
    private func syncSetupView(for platform: SyncPlatform) -> some View {
        NavigationStack {
            Form {
                switch platform {
                case .notion:
                    notionSetupContent
                case .flomo:
                    flomoSetupContent
                case .evernote:
                    comingSoonContent(platform)
                case .youdaoNote:
                    youdaoSetupContent
                case .yuque:
                    comingSoonContent(platform)
                case .obsidian:
                    comingSoonContent(platform)
                }
            }
            .navigationTitle("\(platform.name) 设置")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { selectedPlatform = nil }
                }
            }
        }
    }

    private var notionSetupContent: some View {
        Group {
            Section {
                TextField("Integration Token", text: $notionToken)
                    .textContentType(.password)
                    .onChange(of: notionToken) { _, val in SyncSettingsService.notionToken = val }
                TextField("Database ID", text: $notionDatabaseId)
                    .onChange(of: notionDatabaseId) { _, val in SyncSettingsService.notionDatabaseId = val }
            } header: {
                Text("Notion API 配置")
            } footer: {
                Text("请在 notion.so/my-integrations 创建内部 Integration 获取 Token，并将数据库分享给该 Integration。")
            }
            if SyncSettingsService.isNotionConfigured {
                Section {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Notion 已配置完成")
                            .foregroundStyle(.green)
                    }
                }
            }
            Section {
                Link(destination: URL(string: "https://developers.notion.com/")!) {
                    Label("Notion API 文档", systemImage: "link")
                }
            }
        }
    }

    private var flomoSetupContent: some View {
        Group {
            Section {
                TextField("API URL", text: $flomoApiUrl)
                    .textContentType(.URL)
                    .keyboardType(.URL)
                    .onChange(of: flomoApiUrl) { _, val in SyncSettingsService.flomoApiUrl = val }
            } header: {
                Text("Flomo API 配置")
            } footer: {
                Text("请在 Flomo 设置中找到你的专属 API URL（需要 Flomo 会员）。")
            }
            Section {
                Link(destination: URL(string: "https://flomoapp.com/mine?source=incoming_webhook")!) {
                    Label("获取 Flomo API", systemImage: "link")
                }
            }
        }
    }

    private var youdaoSetupContent: some View {
        Group {
            Section {
                Text("有道云笔记提供完整的 OpenAPI 支持")
                    .foregroundStyle(.secondary)
            } header: {
                Text("配置说明")
            } footer: {
                Text("需要通过 OAuth2 授权方式连接你的有道云笔记账号。")
            }
            Section {
                Link(destination: URL(string: "https://note.youdao.com/open/")!) {
                    Label("有道云笔记 OpenAPI", systemImage: "link")
                }
            }
        }
    }

    private func comingSoonContent(_ platform: SyncPlatform) -> some View {
        Section {
            Text("\(platform.name)同步功能即将上线")
                .foregroundStyle(.secondary)
        } footer: {
            Text(platform.setupHint)
        }
    }

    // MARK: - Helpers

    private func isConfigured(_ platform: SyncPlatform) -> Bool {
        switch platform {
        case .notion: return !notionToken.isEmpty
        case .flomo: return !flomoApiUrl.isEmpty
        default: return false
        }
    }

    private var storageSize: String {
        let url = StorageService.audioDirectory
        guard let files = try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey]) else {
            return "0 MB"
        }
        let totalBytes = files.compactMap { url -> Int? in
            let values = try? url.resourceValues(forKeys: [.fileSizeKey])
            return values?.fileSize
        }.reduce(0, +)
        let mb = Double(totalBytes) / 1_048_576
        return String(format: "%.1f MB", mb)
    }
}

// MARK: - Sync Platforms

enum SyncPlatform: String, Identifiable, CaseIterable {
    case notion, flomo, evernote, youdaoNote, yuque, obsidian

    var id: String { rawValue }

    var name: String {
        switch self {
        case .notion: return "Notion"
        case .flomo: return "Flomo"
        case .evernote: return "印象笔记"
        case .youdaoNote: return "有道云笔记"
        case .yuque: return "语雀"
        case .obsidian: return "Obsidian"
        }
    }

    var description: String {
        switch self {
        case .notion: return "同步到 Notion 数据库"
        case .flomo: return "同步到 Flomo 浮墨笔记"
        case .evernote: return "同步到印象笔记"
        case .youdaoNote: return "同步到有道云笔记"
        case .yuque: return "同步到语雀知识库"
        case .obsidian: return "同步到 Obsidian 本地库"
        }
    }

    var logoLetter: String {
        switch self {
        case .notion: return "N"
        case .flomo: return "f"
        case .evernote: return "印"
        case .youdaoNote: return "有"
        case .yuque: return "雀"
        case .obsidian: return "O"
        }
    }

    var logoColors: [Color] {
        switch self {
        case .notion: return [.black, Color(white: 0.3)]
        case .flomo: return [Color(red: 0.2, green: 0.75, blue: 0.5), Color(red: 0.1, green: 0.6, blue: 0.4)]
        case .evernote: return [Color(red: 0.0, green: 0.65, blue: 0.15), Color(red: 0.0, green: 0.5, blue: 0.1)]
        case .youdaoNote: return [Color(red: 0.9, green: 0.2, blue: 0.2), Color(red: 0.75, green: 0.15, blue: 0.15)]
        case .yuque: return [Color(red: 0.15, green: 0.7, blue: 0.5), Color(red: 0.1, green: 0.55, blue: 0.4)]
        case .obsidian: return [Color(red: 0.45, green: 0.3, blue: 0.85), Color(red: 0.35, green: 0.2, blue: 0.7)]
        }
    }

    var setupHint: String {
        switch self {
        case .notion: return "通过 REST API 创建页面"
        case .flomo: return "通过 POST API 发送笔记（需会员）"
        case .evernote: return "印象笔记 API 需要申请开发者密钥"
        case .youdaoNote: return "有道云笔记提供完整 OpenAPI，支持 OAuth2 授权"
        case .yuque: return "语雀提供开放 API，需创建应用获取 Token"
        case .obsidian: return "通过 Local REST API 插件同步到 Obsidian"
        }
    }
}

// MARK: - Platform Row

struct SyncPlatformRow: View {
    let platform: SyncPlatform
    let isConfigured: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                platformLogo
                VStack(alignment: .leading, spacing: 2) {
                    Text(platform.name).font(.body).foregroundStyle(.primary)
                    Text(platform.description).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if isConfigured {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                } else {
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.quaternary)
                }
            }
        }
    }

    private var platformLogo: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: platform.logoColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Text(platform.logoLetter)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: 34, height: 34)
    }
}
