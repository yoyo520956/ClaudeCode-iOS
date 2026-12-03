import SwiftUI
import Combine

/// 终端视图 - 纯 SwiftUI 渲染（不依赖 SwiftTerm）
/// 显示 Claude Code 输出，底部有输入栏
struct TerminalView: View {
    @ObservedObject var manager: ClaudeCodeManager
    @State private var inputText: String = ""
    @State private var scrollTarget: Int = -1
    
    var body: some View {
        VStack(spacing: 0) {
            // 终端输出区
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(manager.terminalLines.enumerated()), id: \.offset) { index, line in
                            Text(line.isEmpty ? " " : line)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundColor(colorFor(line: line))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .lineLimit(nil)
                                .textSelection(.enabled)
                                .id(index)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .onChange(of: manager.terminalLines.count) { _ in
                    if let last = manager.terminalLines.indices.last {
                        withAnimation(.easeOut(duration: 0.1)) {
                            proxy.scrollTo(last, anchor: .bottom)
                        }
                    }
                }
            }
            
            // 输入栏
            inputBar
        }
        .background(Color(red: 0.02, green: 0.02, blue: 0.05))
    }
    
    // MARK: - 输入栏
    private var inputBar: some View {
        HStack(spacing: 8) {
            Text(">")
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.green)
            
            TextField("输入命令...", text: $inputText)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.white)
                .onSubmit {
                    sendInput()
                }
            
            Button(action: sendInput) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
            }
            .disabled(inputText.isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
    
    private func sendInput() {
        let cmd = inputText
        inputText = ""
        manager.sendCommand(cmd)
    }
    
    // MARK: - 颜色逻辑
    private func colorFor(line: String) -> Color {
        if line.hasPrefix("✓") || line.hasPrefix("✅") || line.lowercased().contains("success") {
            return .green
        }
        if line.hasPrefix("✗") || line.hasPrefix("❌") || line.lowercased().contains("error") {
            return .red
        }
        if line.hasPrefix(">") || line.hasPrefix("$") {
            return .cyan
        }
        if line.hasPrefix("#") {
            return Color(red: 0.7, green: 0.5, blue: 1.0)
        }
        return .white.opacity(0.88)
    }
}
