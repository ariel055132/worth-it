#!/usr/bin/env bash
#
# 打包 Worth It 的可安裝版本（ad-hoc 簽章，未經 Apple 公證）。
#
# 用法：
#   scripts/release.sh            # 版本號取自 Xcode 的 MARKETING_VERSION
#
# 產出（皆在 build/release/）：
#   WorthIt-<版本>.zip   壓縮好的 .app
#   WorthIt-<版本>.dmg   可拖曳到「應用程式」的磁碟映像
#   SHA256SUMS.txt       上述兩個檔案的校驗碼
#
set -euo pipefail

PROJECT="WorthIt.xcodeproj"
SCHEME="WorthIt"
APP_NAME="WorthIt"
VOLUME_NAME="Worth It"

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build/release"
ARCHIVE_PATH="$BUILD_DIR/$APP_NAME.xcarchive"

cd "$ROOT_DIR"

log() { printf '\n==> %s\n' "$*"; }
die() { echo "錯誤：$*" >&2; exit 1; }

# xcode-select 若指向 Command Line Tools，xcodebuild 無法使用；改用已安裝的 Xcode
if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p)" == *CommandLineTools* ]]; then
  [[ -d /Applications/Xcode.app ]] || die "找不到 Xcode，請先安裝 Xcode 或設定 DEVELOPER_DIR"
  export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
fi

# 版本號：從 Release 組態的 build settings 讀出 MARKETING_VERSION
SETTINGS="$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
  -showBuildSettings 2>&1)" || die "xcodebuild -showBuildSettings 失敗：
$SETTINGS"
VERSION="$(awk -F' = ' '/ MARKETING_VERSION = / && !v {v=$2} END {print v}' <<<"$SETTINGS")"
[[ -n "$VERSION" ]] || die "讀不到 MARKETING_VERSION"

ZIP_PATH="$BUILD_DIR/$APP_NAME-$VERSION.zip"
DMG_PATH="$BUILD_DIR/$APP_NAME-$VERSION.dmg"

log "打包 $APP_NAME $VERSION"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

log "xcodebuild archive"
xcodebuild archive \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination "generic/platform=macOS" \
  -archivePath "$ARCHIVE_PATH" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGN_STYLE=Manual \
  DEVELOPMENT_TEAM="" \
  -quiet

APP_PATH="$ARCHIVE_PATH/Products/Applications/$APP_NAME.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "錯誤：找不到 $APP_PATH" >&2
  exit 1
fi

log "驗證簽章"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

log "建立 zip"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

log "建立 dmg"
DMG_STAGING="$BUILD_DIR/dmg"
mkdir -p "$DMG_STAGING"
ditto "$APP_PATH" "$DMG_STAGING/$APP_NAME.app"
ln -s /Applications "$DMG_STAGING/Applications"
hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$DMG_STAGING" \
  -ov -format UDZO \
  "$DMG_PATH" >/dev/null
rm -rf "$DMG_STAGING"

log "計算校驗碼"
(cd "$BUILD_DIR" && shasum -a 256 "$(basename "$ZIP_PATH")" "$(basename "$DMG_PATH")" | tee SHA256SUMS.txt)

cat <<EOF

完成！產出在 ${BUILD_DIR}：
  $(basename "$ZIP_PATH")
  $(basename "$DMG_PATH")
  SHA256SUMS.txt

接下來發佈到 GitHub：
  git tag v$VERSION && git push origin v$VERSION
  然後到 GitHub → Releases → Draft a new release，選 v$VERSION 並上傳上面的檔案。
  （若已安裝 gh：gh release create v$VERSION "$ZIP_PATH" "$DMG_PATH" "$BUILD_DIR/SHA256SUMS.txt"）
EOF
