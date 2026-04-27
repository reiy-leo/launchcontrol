#!/bin/bash

APP_NAME="LaunchControl"
BUILD_DIR=".build"
TARGET_DIR="$HOME/Applications"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"

echo "=== 部署 LaunchControl ==="

echo "1. 正在终止运行中的 $APP_NAME 进程..."
pkill -f "$APP_NAME" 2>/dev/null || true
sleep 1

echo "2. 正在构建 $APP_NAME (Universal)..."

# 构建 arm64
echo "  2a. 构建 arm64..."
swift build -c release --arch arm64 --disable-sandbox 2>&1 | grep -v "^$" || true
if [ ! -f "$BUILD_DIR/arm64-apple-macosx/release/$APP_NAME" ]; then
    echo "  ❌ arm64 构建失败！"
    exit 1
fi
cp "$BUILD_DIR/arm64-apple-macosx/release/$APP_NAME" "$BUILD_DIR/$APP_NAME-arm64"

# 构建 x86_64
echo "  2b. 构建 x86_64..."
swift build -c release --arch x86_64 --disable-sandbox 2>&1 | grep -v "^$" || true
if [ ! -f "$BUILD_DIR/x86_64-apple-macosx/release/$APP_NAME" ]; then
    echo "  ❌ x86_64 构建失败！"
    exit 1
fi
cp "$BUILD_DIR/x86_64-apple-macosx/release/$APP_NAME" "$BUILD_DIR/$APP_NAME-x86_64"

# 创建通用二进制
echo "  2c. 创建通用二进制..."
lipo -create \
    "$BUILD_DIR/$APP_NAME-arm64" \
    "$BUILD_DIR/$APP_NAME-x86_64" \
    -output "$BUILD_DIR/$APP_NAME-universal"

if [ $? -ne 0 ]; then
    echo "  ❌ 创建通用二进制失败！"
    exit 1
fi

lipo -info "$BUILD_DIR/$APP_NAME-universal"

echo "3. 正在创建 .app 包结构..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "Sources/Info.plist" "$APP_BUNDLE/Contents/"
cp "$BUILD_DIR/$APP_NAME-universal" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp -R "$BUILD_DIR/${APP_NAME}_${APP_NAME}.bundle/Resources/"* "$APP_BUNDLE/Contents/Resources/" 2>/dev/null || true
cp "Sources/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/" 2>/dev/null || true

chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"

echo "4. 正在复制到 $TARGET_DIR..."
rm -rf "$TARGET_DIR/$APP_NAME.app"
cp -R "$APP_BUNDLE" "$TARGET_DIR/"

if [ $? -ne 0 ]; then
    echo "❌ 复制失败！"
    exit 1
fi

echo "5. 正在进行代码签名..."
codesign --force --deep -s - "$TARGET_DIR/$APP_NAME.app" 2>/dev/null || true

echo "✅ 部署完成！"
echo "应用已安装到: $TARGET_DIR/$APP_NAME.app"
echo ""
echo "架构: $(lipo -info "$TARGET_DIR/$APP_NAME.app/Contents/MacOS/$APP_NAME" | sed 's/.*://')"
