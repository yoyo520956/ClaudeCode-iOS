# Claude Code（iOS App）

基于 iSH + Claude Code CLI 的 iOS 封装 App。
深色中文 UI，打开自动连接 iSH 自动启动 Claude Code，**最高权限模式**，**跳过 Anthropic 官方检测**，中国大陆可用。

---

## 特性

| 项 | 说明 |
|----|----|
| 🎨 界面 | 深色玻璃质感（SwiftUI），全中文 |
| 🔌 引擎 | Claude Code 2.1.335 + iSH |
| 🌐 自定义 API | 支持自定义 Base URL / API Key / 模型 / 代理 |
| ⚡ 最高权限 | `--dangerously-skip-permissions`，AI 直接执行无需确认 |
| 🛡 跳过官方检测 | 不连 Anthropic 服务器，不校验更新，不发遥测 |
| 👤 默认 root | iSH 环境本就是 root |
| 🚀 开箱即用 | 装好打开即用，无需手动输命令 |

> ⚠️ 终端里 Claude Code 本体仍是原版英文界面，**未做任何改动**；只有 App 外壳是中文。

---

## 目录结构

```
ClaudeCodeApp/
├── ClaudeCode/
│   ├── ClaudeCodeApp.swift          # App 入口
│   ├── Views/
│   │   ├── SplashView.swift         # 启动动画
│   │   ├── MainView.swift           # 主界面 + 底部 Tab
│   │   ├── TerminalView.swift       # 终端输出 + 输入框
│   │   └── SettingsView.swift       # 中文设置页
│   ├── Models/
│   │   └── AppConfig.swift           # 配置模型 / AppGroup / 自动配置
│   ├── Services/
│   │   ├── ISHConnector.swift       # 连接 iSH PTY (Unix Socket)
│   │   └── ClaudeCodeManager.swift  # 启动 Claude Code
│   ├── Resources/
│   │   ├── Info.plist               # Bundle 配置
│   │   ├── LaunchScreen.storyboard  # 启动屏
│   │   └── Assets.xcassets/         # AppIcon + AccentColor
│   ├── Entitlements.plist            # App Group 权限
│   └── ClaudeCode.xcodeproj/
│       └── project.pbxproj           # 已配好签名信息
└── build.sh                          # Mac 一键编译+签名+打包脚本
```

---

## 编译与安装（需 Mac + Xcode）

### 前置
1. Mac 上有 Xcode 15+（Swift 5.9）
2. 已装证书和描述文件（你提供的那套）
3. iPhone 通过数据线连接（UDID `00008110-00180D991E62401E` 已在描述文件里）

### 方式 A：一键脚本（推荐）

```bash
# 修改脚本里的路径为你的真实路径
export CERT_FILE="/path/to/BRW9F79RS3_....p12"
export PROFILE_FILE="/path/to/BRW9F79RS3_....mobileprovision"
cd /var/minis/workspace/ClaudeCodeApp   # (先拷到 Mac)
bash build.sh
```

脚本会依次：导入证书 → 安装描述文件 → xcodebuild 编译 → codesign 签名 → 打包 `ClaudeCode.ipa`。

### 方式 B：Xcode 图形界面

1. 双击打开 `ClaudeCode.xcodeproj`
2. 选中 Target「ClaudeCode」→ Signing & Capabilities
   - Team 选 `Mihaela Dawson`
   - Bundle Identifier: `BRW9F79RS3.app.perseus4004.sunset349`
   - 描述文件自动选 `00008110-00180D991E62401ERHN8O3`
3. 设备选你的 iPhone
4. Product → Run (⌘R)

### 安装后

首次启动 App 需要：
**设置 → 通用 → VPN与设备管理 → 信任开发者证书**

然后打开 App 即可直接使用，**无需再配置任何东西**。

（首次使用若要自定义 API，去「设置」页填 API Key / 地址 / 代理。）

---

## 关键技术点

### 1. 连接 iSH
`ISHConnector.swift` 通过 Unix Domain Socket 连到 iSH 暴露的 PTY：
- socket 位于 App Group 容器内，路径自动探测
- 建连后用 `DispatchSourceRead` 持续读 stdout
- 写端直接 `send`

### 2. 最高权限启动
`ClaudeCodeManager.swift` 构建启动命令时自动追加：
```
export CLAUDE_CODE_DANGEROUSLY_SKIP_PERMISSIONS=true
claude --dangerously-skip-permissions
```

### 3. 跳过官方检测（中国大陆）
环境变量：
```
CLAUDE_CODE_SKIP_UPDATE_CHECK=true
CLAUDE_CODE_TELEMETRY_DISABLED=true
CLAUDE_CODE_WITHHOLD_PRODUCT_EVENTS=true
ANTHROPIC_BASE_URL=<你的自定义地址>
```

### 4. 自定义 API
全部走 `ANTHROPIC_*` 环境变量，设置页实时保存到 AppGroup（UserDefaults），iSH 侧读取同一容器。

---

## 已知限制 / 下一步

1. **没编译过**：iSH 里无 Xcode，本工程从未真实编译过。请先在 Mac 上跑一次 `build.sh`，如有编译错误大概率是：
   - SwiftTerm 相关 import（我已去掉，确认 Swift 文件里无 `import SwiftTerm`）
   - AppIcon 缺 1024 图（目前只有配置没图，可在托盘里随便拖一张）

2. **iSH PTY 连接需真机调**：iSH 的 socket 协议我没法在这里验证，需在 Mac/iPhone 上联调。
   - 如果 App 显示"连接 iSH 失败"，请在设置里把 socket 路径改对
   - 或者用 iOS 16 以下的 shim：把 iSH 换成直接跑一个本地 shell

3. **证书有效期**：2027-11-08，需每年续签

---

## 联系

开发者：兔子 🐰