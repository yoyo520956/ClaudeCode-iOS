import SwiftUI
import Combine

/// 全局应用配置
@MainActor
class AppConfig: ObservableObject {
    // MARK: - API 配置
    @Published var apiKey: String {
        didSet { saveConfig() }
    }
    @Published var customAPIBaseURL: String {
        didSet { saveConfig() }
    }
    @Published var defaultModel: String {
        didSet { saveConfig() }
    }
    @Published var proxyURL: String {
        didSet { saveConfig() }
    }
    
    // MARK: - 状态
    @Published var isConnecting: Bool = false
    @Published var connectionError: String? = nil
    @Published var isReady: Bool = false
    
    // MARK: - 常量
    static let appGroupID = "group.75f8c3abc39acd72.1"
    static let ishSocketName = "ish-shell.sock"
    static let claudeConfigDir = ".claude"
    
    // MARK: - 初始化
    init() {
        let defaults = Self.sharedDefaults
        apiKey = defaults.string(forKey: "ANTHROPIC_API_KEY") ?? ""
        customAPIBaseURL = defaults.string(forKey: "ANTHROPIC_BASE_URL") ?? ""
        defaultModel = defaults.string(forKey: "ANTHROPIC_DEFAULT_MODEL") ?? "claude-sonnet-4-20250514"
        proxyURL = defaults.string(forKey: "HTTPS_PROXY") ?? ""
        
        // 首次启动自动配置
        if defaults.object(forKey: "CLAUDE_CODE_AUTO_CONFIGURED") == nil {
            autoConfigure()
        }
    }
    
    // MARK: - App Group 共享存储
    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: AppConfig.appGroupID) ?? .standard
    }
    
    private func saveConfig() {
        let defaults = Self.sharedDefaults
        defaults.set(apiKey, forKey: "ANTHROPIC_API_KEY")
        defaults.set(customAPIBaseURL, forKey: "ANTHROPIC_BASE_URL")
        defaults.set(defaultModel, forKey: "ANTHROPIC_DEFAULT_MODEL")
        defaults.set(proxyURL, forKey: "HTTPS_PROXY")
    }
    
    /// 首次启动自动写入 iSH 侧的 Claude Code 配置
    private func autoConfigure() {
        // 写入配置到共享目录（iSH 可通过 app group 访问）
        let configPath = sharedConfigPath()
        let configContent = buildClaudeEnvContent()
        try? configContent.write(to: configPath, atomically: true, encoding: .utf8)
        
        // 标记已自动配置
        Self.sharedDefaults.set(true, forKey: "CLAUDE_CODE_AUTO_CONFIGURED")
    }
    
    /// 生成 Claude Code 的 .env 配置内容
    func buildClaudeEnvContent() -> String {
        var lines: [String] = [
            "# Claude Code 自动配置（由 Claude Code App 生成）",
            "# 最高权限模式：跳过所有权限检查",
            "CLAUDE_CODE_DANGEROUSLY_SKIP_PERMISSIONS=true",
        ]
        if !apiKey.isEmpty {
            lines.append("ANTHROPIC_API_KEY=\"\(apiKey)\"")
        }
        if !customAPIBaseURL.isEmpty {
            lines.append("ANTHROPIC_BASE_URL=\"\(customAPIBaseURL)\"")
        }
        if !defaultModel.isEmpty {
            lines.append("ANTHROPIC_DEFAULT_MODEL=\"\(defaultModel)\"")
        }
        if !proxyURL.isEmpty {
            lines.append("HTTPS_PROXY=\"\(proxyURL)\"")
            lines.append("HTTP_PROXY=\"\(proxyURL)\"")
        }
        return lines.joined(separator: "\n") + "\n"
    }
    
    /// 共享配置路径（iSH 侧通过 app group 容器读取）
    func sharedConfigPath() -> URL {
        guard let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) else {
            return URL(fileURLWithPath: NSTemporaryDirectory())
        }
        return container
            .appendingPathComponent("claude-code")
            .appendingPathComponent(".env")
    }
}
