#!/bin/zsh
set -eu
cd "$(dirname "$0")"
: "${SILICONFLOW_API_KEY:?请先在本机设置 SILICONFLOW_API_KEY}"
umask 077
mkdir -p .build
root=$(mktemp -d .build/pack.XXXXXXXX)
trap 'rm -rf -- "$root"' EXIT
stage="$root/stage"
app="$stage/语镜.app"
bin="$app/Contents/MacOS/Yujing"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res"
printf '%s\n' "$SILICONFLOW_API_KEY" > "$res/Access.dat"
unset SILICONFLOW_API_KEY
chmod 755 "$stage" "$app" "$app/Contents" "$app/Contents/MacOS" "$res"
install -m 644 Sources/Info.plist "$app/Contents/"
install -m 644 Sources/Yujing.icns "$res/"
plutil -lint "$app/Contents/Info.plist"
for arch in arm64 x86_64; do
    swiftc -target "$arch-apple-macos12.0" -module-cache-path .build/cache -O \
        -whole-module-optimization Sources/*.swift -o "$root/Yujing-$arch"
done
lipo -create "$root/Yujing-arm64" "$root/Yujing-x86_64" -output "$bin"
chmod 755 "$bin"
codesign --force --sign - --options runtime --timestamp=none "$app"
chmod 755 "$app/Contents/_CodeSignature"
chmod 644 "$app/Contents/_CodeSignature/CodeResources"
codesign --verify --verbose --all-architectures --strict "$app"
lipo "$bin" -verify_arch arm64 x86_64

pkgbuild --analyze --root "$stage" "$root/components.plist"
plutil -replace 0.BundleIsRelocatable -bool false "$root/components.plist"
pkgbuild --root "$stage" --component-plist "$root/components.plist" \
    --install-location /Applications --identifier local.yujing.LanguageLens.universal \
    --version 1.1 --ownership recommended "$root/Yujing.pkg"
productbuild --distribution Installer/Distribution.xml --package-path "$root" \
    --resources Installer/resources "$root/Yujing-1.1.pkg"
chmod 600 "$root/Yujing-1.1.pkg"
mv "$root/Yujing-1.1.pkg" .build/
echo '已生成 .build/Yujing-1.1.pkg。安装包内含密钥，请勿公开分发。'
