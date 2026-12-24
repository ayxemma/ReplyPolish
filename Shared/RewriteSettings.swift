import Foundation

enum AppConfig {
    /// Shared storage between the app and the keyboard. Must match both .entitlements files.
    static let appGroup = "group.com.rewritekb.a7f3"
}

/// An AI service that speaks the OpenAI "chat completions" format.
struct Provider: Identifiable, Hashable {
    let id: String
    let name: String
    let baseURL: String
    let model: String
    let keyHint: String

    static let defaultID = "openai"

    static let all: [Provider] = [
        Provider(id: "openai", name: "OpenAI (ChatGPT)",
                 baseURL: "https://api.openai.com/v1", model: "gpt-5.4-mini",
                 keyHint: "Get a key at platform.openai.com → API keys."),
        Provider(id: "deepseek", name: "DeepSeek (works in China)",
                 baseURL: "https://api.deepseek.com", model: "deepseek-flash",
                 keyHint: "Get a key at platform.deepseek.com → API keys."),
        Provider(id: "qwen", name: "Qwen / Alibaba (works in China)",
                 baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1", model: "qwen-flash",
                 keyHint: "Get a key at bailian.console.aliyun.com → API-KEY."),
        Provider(id: "custom", name: "Custom",
                 baseURL: "", model: "",
                 keyHint: "Any OpenAI-compatible service. Enter its base URL and model."),
    ]

    static func find(_ id: String) -> Provider {
        all.first { $0.id == id } ?? all[0]
    }
}

enum SettingsKey {
    static let provider = "provider"
    static let baseURL = "baseURL"
    static let model = "model"
    static let apiKey = "apiKey"
    static let extra = "extraInstruction"
    static let settingsVersion = "settingsVersion"
    static let contextSeenCount = "contextSeenCount"
    static let contextSeenAt = "contextSeenAt"
    static let contextDoneCount = "contextDoneCount"
}

enum SharedDefaults {
    static let store: UserDefaults = UserDefaults(suiteName: AppConfig.appGroup) ?? .standard
}

struct RewriteSettings {
    var baseURL: String
    var model: String
    var apiKey: String
    var extraInstruction: String

    /// Old default names that the services no longer serve, with what replaces them.
    static let retiredModels: [String: String] = [
        "gpt-5-mini": "gpt-5.4-mini",
        "deepseek-chat": "deepseek-flash",
    ]
    static let retiredBaseURLs: [String: String] = [
        "https://api.deepseek.com/v1": "https://api.deepseek.com",
    ]

    /// Rewrites saved settings that still use a retired default.
    static func migrate() {
        let d = SharedDefaults.store
        if let m = d.string(forKey: SettingsKey.model), let new = retiredModels[m] {
            d.set(new, forKey: SettingsKey.model)
        }
        if let u = d.string(forKey: SettingsKey.baseURL), let new = retiredBaseURLs[u] {
            d.set(new, forKey: SettingsKey.baseURL)
        }
        // Version 2: the OpenAI default moved from gpt-6-luna to the smarter gpt-5.4-mini.
        // Runs once, so a model the user picks by hand later is left alone.
        if d.integer(forKey: SettingsKey.settingsVersion) < 2 {
            if d.string(forKey: SettingsKey.model) == "gpt-6-luna" {
                d.set("gpt-5.4-mini", forKey: SettingsKey.model)
            }
            d.set(2, forKey: SettingsKey.settingsVersion)
        }
    }

    static func load() -> RewriteSettings {
        migrate()
        let d = SharedDefaults.store
        let preset = Provider.find(d.string(forKey: SettingsKey.provider) ?? Provider.defaultID)
        return RewriteSettings(
            baseURL: nonEmpty(d.string(forKey: SettingsKey.baseURL)) ?? preset.baseURL,
            model: nonEmpty(d.string(forKey: SettingsKey.model)) ?? preset.model,
            apiKey: (d.string(forKey: SettingsKey.apiKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            extraInstruction: d.string(forKey: SettingsKey.extra) ?? ""
        )
    }

    private static func nonEmpty(_ s: String?) -> String? {
        guard let t = s?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        return t
    }
}
