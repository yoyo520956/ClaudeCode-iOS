#!/bin/bash
# Claude Code iOS App 构建脚本
# 在 Mac 上运行此脚本完成编译 + 签名 + 安装

set -e

APP_NAME="ClaudeCode"
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)/ClaudeCode"
BUILD_DIR="$(pwd)/build"
TEAM_ID="BRW9F79RS3"
BUNDLE_ID="BRW9F79RS3.app.perseus4004.sunset349"
CERT_FILE="/path/to/BRW9F79RS3_6F72C552307696E10504DA4AF1C42C40.p12"
CERT_PASSWORD="1"
PROFILE_FILE="/path/to/BRW9F79RS3_6F72C552307696E10504DA4AF1C42C40.mobileprovision"

echo "============================================"
echo "   Claude Code App 构建"
echo "============================================"

# 1. 导入证书
echo ""
echo "[1/5] 导入开发证书..."
security import "$CERT_FILE" \
    -P "$CERT_PASSWORD" \
    -k ~/Library/Keychains/login.keychain-db \
    2>/dev/null || echo "   证书已存在，跳过"

# 2. 安装描述文件
echo ""
echo "[2/5] 安装描述文件..."
# 将 mobileprovision 安装到正确位置
PROFILE_UUID=$(python3 -c "
import plistlib
with open('$PROFILE_FILE', 'rb') as f:
    data = f.read()
start = data.find(b'<?xml')
end = data.rfind(b'</plist>')
d = plistlib.loads(data[start:end+8])
print(d.get('UUID', 'unknown'))
" 2>/dev/null || echo "00008110-00180D991E62401ERHN8O3")

PROFILE_PATH="$HOME/Library/MobileDevice/Provisioning Profiles/$PROFILE_UUID.mobileprovision"
mkdir -p "$HOME/Library/MobileDevice/Provisioning Profiles"
cp "$PROFILE_FILE" "$PROFILE_PATH"
echo "   已安装: $PROFILE_UUID"

# 3. 编译
echo ""
echo "[3/5] 编译 $APP_NAME..."
cd "$PROJECT_DIR"
xcodebuild \
    -project ClaudeCode/ClaudeCode.xcodeproj \
    -scheme ClaudeCode \
    -configuration Release \
    -destination "generic/platform=iOS" \
    -derivedDataPath "$BUILD_DIR" \
    CODE_SIGN_IDENTITY="iPhone Developer" \
    DEVELOPMENT_TEAM="$TEAM_ID" \
    PROVISIONING_PROFILE_SPECIFIER="$PROFILE_UUID" \
    PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
    clean build 2>&1 | grep -E "BUILD|error:|warning:.*error" || true

APP_PATH="$BUILD_DIR/Build/Products/Release-iphoneos/ClaudeCode.app"
if [ ! -d "$APP_PATH" ]; then
    # 尝试其他路径
    APP_PATH=$(find "$BUILD_DIR" -name "ClaudeCode.app" -maxdepth 5 2>/dev/null | head -1)
fi

if [ -z "$APP_PATH" ] || [ ! -d "$APP_PATH" ]; then
    echo "❌ 编译失败！"
    exit 1
fi
echo "   ✅ 编译成功: $APP_PATH"

# 4. 签名
echo ""
echo "[4/5] 代码签名..."
codesign \
    --force \
    --sign "iPhone Developer" \
    --entitlements "$PROJECT_DIR/Entitlements.plist" \
    "$APP_PATH" 2>/dev/null || \
codesign --force --sign "iPhone Developer" "$APP_PATH"

echo "   ✅ 签名完成"

# 5. 打包 IPA
echo ""
echo "[5/5] 打包 IPA..."
cd "$BUILD_DIR/Build/Products/Release-iphoneos"
rm -rf Payload
mkdir Payload
cp -R "ClaudeCode.app" Payload/
cd Payload
zip -r ../../ClaudeCode.ipa .
cd ../..
echo "   ✅ IPA 已生成: $BUILD_DIR/ClaudeCode.ipa"

echo ""
echo "============================================"
echo "   🎉 构建完成！"
echo "============================================"
echo ""
echo "安装到手机："
echo "  方式1: 用数据线连接后，在 Finder 中拖拽 ClaudeCode.ipa 到手机图标"
echo "  方式2: 使用 AltStore 安装:"
echo "    altstore install $BUILD_DIR/ClaudeCode.ipa"
echo "  方式3: 使用 Xcode 直接运行到手机"
echo ""
echo "首次安装后需要在 iPhone 设置 → 通用 → VPN与设备管理中信任开发者证书。"
echo ""
