import SwiftUI

/// 中文设置页面
struct SettingsView: View {
    @EnvironmentObject var appConfig: AppConfig
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // API 配置区
                sectionView(icon: "key.fill", title: "API 配置") {
                    configRow(label: "API 密钥", placeholder: "sk-xxxxxxxxxxxxxxxx")
                        .textField("输入 API Key", text: $appConfig.apiKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                    
                    Divider().tint(.gray.opacity(0.3))
                    
                    configRow(label: "自定义地址", placeholder: "https://your-api.example.com")
                        .textField("API 地址（留空=官方）", text: $appConfig.customAPIBaseURL)
                        .autocorrectionDisabled()
                    
                    Divider().tint(.gray.opacity(0.3))
                    
                    modelPicker
                }
                
                // 网络配置区
                sectionView(icon: "globe", title: "网络代理") {
                    configRow(label: "代理地址", placeholder: "http://127.0.0.1:7890")
                        .textField("HTTP 代理（国内必填）", text: $appConfig.proxyURL)
                        .autocorrectionDisabled()
                }
                
                // 权限说明区
                sectionView(icon: "shield.checkered", title: "权限模式") {
                    HStack {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundStyle(.green)
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("最高权限模式已启用")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(.white)
                            Text("AI 可自动执行所有操作，无需逐步确认。跳过了 Anthropic 官方在线检测。")
                                .font(.caption)
                                .foregroundStyle(.gray)
                        }
                        Spacer()
                    }
                }
                
                // 关于区
                sectionView(icon: "info.circle", title: "关于") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("版本")
                                .foregroundStyle(.gray)
                            Spacer()
                            Text("1.0.0")
                                .font(.caption)
                                .foregroundStyle(.white)
                        }
                        HStack {
                            Text("引擎")
                                .foregroundStyle(.gray)
                            Spacer()
                            Text("Claude Code 2.1.335 + iSH")
                                .font(.caption)
                                .foregroundStyle(.white)
                        }
                        HStack {
                            Text("状态")
                                .foregroundStyle(.gray)
                            Spacer()
                            Text(appConfig.isReady ? "运行中" : "待机")
                                .font(.caption)
                                .foregroundStyle(appConfig.isReady ? .green : .orange)
                        }
                    }
                }
                
                Spacer()
            }
            .padding(20)
        }
        .background(Color(red: 0.02, green: 0.02, blue: 0.05))
    }
    
    // MARK: - 组件
    
    private func sectionView(icon: String, title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.orange)
                Text(title)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
            }
            
            VStack(spacing: 12) {
                content()
            }
            .padding(16)
            .background(.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.white.opacity(0.06), lineWidth: 1)
            )
        }
    }
    
    private func configRow(label: String, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.gray)
        }
    }
    
    private var modelPicker: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("模型")
                    .font(.caption)
                    .foregroundStyle(.gray)
            }
            Spacer()
            Picker("模型", selection: $appConfig.defaultModel) {
                Text("Claude Sonnet 4").tag("claude-sonnet-4-20250514")
                Text("Claude Opus 4").tag("claude-opus-4-20250514")
                Text("Claude Haiku").tag("claude-haiku-3-20250101")
                Text("自定义").tag("__custom__")
            }
            .tint(.orange)
            .frame(width: 180)
        }
    }
}
