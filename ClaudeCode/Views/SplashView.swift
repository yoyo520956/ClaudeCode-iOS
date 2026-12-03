import SwiftUI

/// 启动闪屏 - 简洁动画
struct SplashView: View {
    let onFinished: () -> Void
    @State private var progress: Double = 0
    @State private var stepText = "正在连接 iSH..."
    
    var body: some View {
        ZStack {
            // 背景
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.05, blue: 0.12),
                          Color(red: 0.1, green: 0.06, blue: 0.18)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 32) {
                Spacer()
                
                // Logo
                ZStack {
                    Circle()
                        .fill(.orange.opacity(0.15))
                        .frame(width: 120, height: 120)
                    Image(systemName: "terminal.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.orange)
                }
                
                VStack(spacing: 8) {
                    Text("Claude Code")
                        .font(.system(.largeTitle, design: .rounded))
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                    
                    Text("最高权限模式 · 已就绪")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }
                
                Spacer()
                
                // 进度条
                VStack(spacing: 12) {
                    ProgressView(value: progress)
                        .tint(.orange)
                        .frame(width: 240)
                    
                    Text(stepText)
                        .font(.caption)
                        .foregroundStyle(.gray)
                }
                
                Spacer()
                Spacer()
            }
            .padding(.horizontal, 40)
        }
        .onAppear {
            animateProgress()
        }
    }
    
    private func animateProgress() {
        let steps: [(Double, String)] = [
            (0.3, "正在连接 iSH..."),
            (0.6, "正在加载 Claude Code..."),
            (0.9, "正在配置最高权限..."),
            (1.0, "启动完成")
        ]
        
        for (value, text) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    progress = value
                    stepText = text
                }
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            onFinished()
        }
    }
}
