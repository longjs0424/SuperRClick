#!/bin/bash
# Run explicitly in Terminal: the containing app is sandboxed and cannot use
# PlugInKit's management service. Never change the user's extension election.
set -euo pipefail

fail() { echo "修复失败 / Repair failed: $*" >&2; exit 1; }
APP="$(cd "$(dirname "$0")/../.." && pwd -P)"
EXT="$APP/Contents/PlugIns/SuperRClickFinderSync.appex"
ID=com.haoqiqin.SuperRClick.FinderSync
PB=/usr/libexec/PlistBuddy

echo 'Super RClick — Finder 扩展注册修复 / Finder extension registration'
echo "$APP"
case "$(dirname "$APP")" in
    /Applications|"$HOME/Applications") ;;
    *) fail '请先将应用移到“应用程序”再运行。Move the app to Applications first.' ;;
esac
[[ "$("$PB" -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist")" == com.haoqiqin.SuperRClick ]] || fail 'Unexpected application identifier.'
[[ -d "$EXT" ]] || fail '缺少 Finder 扩展，请重新安装。Finder extension is missing; reinstall the app.'
[[ "$("$PB" -c 'Print :CFBundleIdentifier' "$EXT/Contents/Info.plist")" == "$ID" ]] || fail 'Unexpected extension identifier.'
[[ "$("$PB" -c 'Print :NSExtension:NSExtensionPointIdentifier' "$EXT/Contents/Info.plist")" == com.apple.FinderSync ]] || fail 'Invalid extension point.'
/usr/bin/codesign --verify --strict --deep "$APP" || fail '应用签名损坏，请重新安装。Invalid signature; reinstall the app.'
sandboxed="$(/usr/bin/codesign -d --entitlements - --xml "$EXT" 2>/dev/null | /usr/bin/plutil -extract 'com\.apple\.security\.app-sandbox' raw -o - -)" || fail 'Missing sandbox entitlement.'
[[ "$sandboxed" == true ]] || fail 'Finder extension must retain its sandbox entitlement.'

LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREGISTER" -f "$APP"
/usr/bin/pluginkit -a "$EXT"

# pluginkit can return success even when registration was rejected. Confirm
# that THIS installed copy appears, rather than accepting another app version.
registered=false
for attempt in 1 2 3 4 5; do
    if listing="$(/usr/bin/pluginkit -m -A -D -v -i "$ID" 2>&1)" && [[ "$listing" == *"$EXT"* ]]; then
        registered=true
        break
    fi
    /bin/sleep 1
done
echo "$listing"
[[ "$registered" == true ]] || fail '系统尚未确认注册，请保留上面的诊断信息。Registration could not be confirmed; retain the diagnostics above.'

echo
echo '注册已确认。请在系统设置中启用 Super RClick，然后返回使用向导检查。'
echo 'Registration confirmed. Enable Super RClick in System Settings, then return to Setup.'
echo '通用 → 登录项与扩展 → 按 App → SuperRClick（部分系统显示为“文件提供程序”）。'
echo 'General → Login Items & Extensions → By App → SuperRClick (may appear under File Providers).'
echo '此操作不会自动启用扩展或重启 Finder。No extension election was changed; Finder was not restarted.'
/usr/bin/open 'x-apple.systempreferences:com.apple.LoginItems-Settings.extension'
