import SwiftUI

/// 主视图：底部双 Tab + 顶部状态栏
struct MainView: View {
    @EnvironmentObject var appConfig: AppConfig
    @State private var selectedTab: Int = 0
    @State private var showSplash: Bool = true
    @StateObject private var ccManager: ClaudeCodeManager
    
    init() {
        // 用占位先拿到一个 manager，AppConfig 在 onAppear 注入
        let placeholderConfig = AppConfig()
        _ccManager = StateObject(wrappedValue: ClaudeCodeManager(appConfig: placeholderConfig))
    }
    
    var body: some View {
        if showSplash {
            SplashView {
                withAnimation(.easeOut(duration: 0.4)) {
                    showSplash = false
                }
                // 注入真实配置并启动
                injectAndStart()
            }
        } else {
            ZStack {
                // 深色渐变背景
                LinearGradient(
                    colors: [
                        Color(red: 0.04, green: 0.04, blue: 0.08),
                        Color(red: 0.08, green: 0.05, blue: 0.12)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 顶部状态栏
                    topBar
                    
                    // 主内容区
                    if selectedTab == 0 {
                        TerminalView(manager: ccManager)
                    } else {
                        SettingsView()
                            .environmentObject(appConfig)
                    }
                    
                    // 底部导航
                    tabBar
                }
            }
        }
    }
    
    // MARK: - 顶部状态栏
    private var topBar: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "terminal.fill")
                    .font(.title3)
                    .foregroundStyle(.orange)
                Text("Claude Code")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
            }
            
            Spacer()
            
            // 连接状态指示灯
            HStack(spacing: 6) {
                Circle()
                    .fill(ccManager.isStarted ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(ccManager.isStarted ? "已连接" : "未连接")
                    .font(.caption)
                    .foregroundStyle(.gray)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial, in: Capsule())
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }
    
    // MARK: - 底部导航栏
    private var tabBar: some View {
        HStack(spacing: 0) {
            tabButton(icon: "terminal", label: "终端", index: 0)
            tabButton(icon: "gear", label: "设置", index: 1)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 40)
        .background(.ultraThinMaterial)
    }
    
    private func tabButton(icon: String, label: String, index: Int) -> some View {
        VStack(spacing: 4) {
            Image(systemName: selectedTab == index ? "\(icon).fill" : icon)
                .font(.title3)
                .foregroundStyle(selectedTab == index ? .orange : .gray)
            Text(label)
                .font(.caption2)
                .foregroundStyle(selectedTab == index ? .orange : .gray)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = index
            }
        }
    }
    
    // MARK: - 注入配置并启动
    private func injectAndStart() {
        // 将 environmentObject 的配置注入 manager
        ccManager.appConfig = appConfig
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            ccManager.start()
        }
    }
}
