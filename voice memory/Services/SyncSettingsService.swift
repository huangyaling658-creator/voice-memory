import Foundation

struct SyncSettingsService {

    private static let notionTokenKey = "sync_notion_token"
    private static let notionDatabaseIdKey = "sync_notion_database_id"
    private static let flomoApiUrlKey = "sync_flomo_api_url"

    // MARK: - Notion

    static var notionToken: String {
        get { UserDefaults.standard.string(forKey: notionTokenKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: notionTokenKey) }
    }

    static var notionDatabaseId: String {
        get { UserDefaults.standard.string(forKey: notionDatabaseIdKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: notionDatabaseIdKey) }
    }

    static var isNotionConfigured: Bool {
        !notionToken.isEmpty && !notionDatabaseId.isEmpty
    }

    // MARK: - Flomo

    static var flomoApiUrl: String {
        get { UserDefaults.standard.string(forKey: flomoApiUrlKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: flomoApiUrlKey) }
    }

    static var isFlomoConfigured: Bool {
        !flomoApiUrl.isEmpty
    }

    // MARK: - Available Platforms

    static var configuredPlatforms: [SyncTarget] {
        var platforms: [SyncTarget] = []
        if isNotionConfigured { platforms.append(.notion) }
        if isFlomoConfigured { platforms.append(.flomo) }
        return platforms
    }

    static var hasAnySyncConfigured: Bool {
        !configuredPlatforms.isEmpty
    }
}

enum SyncTarget: String, Identifiable {
    case notion, flomo

    var id: String { rawValue }

    var name: String {
        switch self {
        case .notion: return "Notion"
        case .flomo: return "Flomo"
        }
    }

    var icon: String {
        switch self {
        case .notion: return "doc.text"
        case .flomo: return "leaf.fill"
        }
    }
}
