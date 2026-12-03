import Foundation
import Combine

/// Claude Code 会话管理器
/// 自动连接 iSH → 加载配置 → 启动 Claude Code（最高权限模式）
final class ClaudeCodeManager: ObservableObject {
    // MARK: - Published
    @Published var statusText: String = "准备中..."
    @Published var isStarted: Bool = false
    @Published var terminalLines: [String] = []
    
    // MARK: - 可注入配置
    var appConfig: AppConfig
    
    // MARK: - 私有
    private let connector = ISHConnector()
    private var outputSub: AnyCancellable?
    private var outputBuffer = ""
    
    /// 终端输出流（供外部订阅，保留但终端渲染走 terminalLines）
    var terminalOutput: AnyPublisher<Data, Never> {
        connector.outputSubject.eraseToAnyPublisher()
    }
    
    init(appConfig: AppConfig) {
        self.appConfig = appConfig
    }
    
    // MARK: - 启动
    /// 连接 iSH 并自动启动 Claude Code
    func start() {
        statusText = "正在连接 iSH..."
        
        // 订阅 iSH 输出
        connector.outputSubject
            .receive(on: DispatchQueue.main)
            .sink { [weak self] data in
                self?.appendOutput(data)
            }
            .store(in: &outputSub)
        
        // 后台连接
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            
            guard self.connector.connect() else {
                DispatchQueue.main.async {
                    self.statusText = "❌ 连接 iSH 失败"
                }
                return
            }
            
            DispatchQueue.main.async {
                self.statusText = "正在启动 Claude Code..."
            }
            
            // 构建启动命令（自动配置 + 最高权限 + 跳过官方检测）
            let command = self.buildStartupCommand()
            self.connector.sendCommand(command)
            
            DispatchQueue.main.async {
                self.statusText = "运行中"
                self.isStarted = true
            }
        }
    }
    
    // MARK: - 输入
    /// 发送命令文本
    func sendCommand(_ cmd: String) {
        connector.sendCommand(cmd + "\n")
    }
    
    /// 发送原始数据
    func sendRaw(_ data: Data) {
        connector.send(data)
    }
    
    /// 停止会话
    func stop() {
        connector.sendCommand("\u{03}") // Ctrl+C
        connector.disconnect()
        isStarted = false
        statusText = "已停止"
    }
    
    deinit {
        connector.disconnect()
    }
    
    // MARK: - Private
    
    private func appendOutput(_ data: Data) {
        let text = String(data: data, encoding: .utf8) ?? ""
        outputBuffer += text
        
        // 按行分割
        while let nlIndex = outputBuffer.firstIndex(of: "\n") {
            let line = String(outputBuffer[..<nlIndex])
            outputBuffer.removeSubrange(outputBuffer.startIndex...nlIndex)
            
            terminalLines.append(line)
            // 限制 500 行
            if terminalLines.count > 500 {
                terminalLines.removeFirst(terminalLines.count - 500)
            }
        }
    }
    
    /// 构建完整启动命令（含环境变量）
    private func buildStartupCommand() -> String {
        var lines: [String] = []
        
        // 最高权限
        lines.append("export CLAUDE_CODE_DANGEROUSLY_SKIP_PERMISSIONS=true")
        
        // 跳过官方检测（中国大陆可用）
        lines.append("export CLAUDE_CODE_SKIP_UPDATE_CHECK=true")
        lines.append("export CLAUDE_CODE_TELEMETRY_DISABLED=true")
        lines.append("export CLAUDE_CODE_WITHHOLD_PRODUCT_EVENTS=true")
        
        // API 配置
        if !appConfig.apiKey.isEmpty {
            lines.append("export ANTHROPIC_API_KEY=\"\(appConfig.apiKey)\"")
        }
        if !appConfig.customAPIBaseURL.isEmpty {
            lines.append("export ANTHROPIC_BASE_URL=\"\(appConfig.customAPIBaseURL)\"")
        }
        if !appConfig.defaultModel.isEmpty {
            lines.append("export ANTHROPIC_DEFAULT_MODEL=\"\(appConfig.defaultModel)\"")
        }
        if !appConfig.proxyURL.isEmpty {
            lines.append("export HTTPS_PROXY=\"\(appConfig.proxyURL)\"")
            lines.append("export HTTP_PROXY=\"\(appConfig.proxyURL)\"")
        }
        
        // 启动 Claude Code
        lines.append("cd /var/minis/workspace 2>/dev/null || cd /")
        lines.append("claude --dangerously-skip-permissions 2>&1")
        lines.append("exit")  // 结束后保持 shell
        
        return lines.joined(separator: "\n") + "\n"
    }
}
