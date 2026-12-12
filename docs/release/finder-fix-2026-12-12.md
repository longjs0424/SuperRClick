# Super RClick — Finder 修复版 / Finder Fix

Based on upstream `CalvinQin/SuperRClick` commit `f9b88ae` (0.3.0-beta.3). This is a community fork release with the original MIT license retained. The embedded marketing version remains 0.3.0; the release tag identifies this fork's repair package.

## 修复内容

- 新增“修复 Finder 扩展”按钮：在 Terminal 中校验签名及沙盒 entitlement，刷新注册，并确认实际安装路径。
- 区分未放入“应用程序”和缺少内嵌扩展的情况，给出对应提示。
- 向导切换步骤时刷新扩展状态，长提示可以滚动查看。
- 修复本地签名版本取得 App Group URL 后实际无写权限的问题，主应用与 Finder 扩展共用私有的按用户划分的回退目录。
- 打包检查覆盖 Finder 扩展的沙盒 entitlement 和可执行修复工具。

## 安装

1. 下载 `SuperRClick-Finder-Fix.dmg` 和 `SHA256SUMS.txt`。可使用 `shasum -a 256 SuperRClick-Finder-Fix.dmg` 对照校验值。
2. 把 `SuperRClick.app` 拖进 Applications，从那里启动。
3. 在向导中打开系统扩展设置并启用 SuperRClick。部分系统将它放在“通用 → 登录项与扩展 → 文件提供程序”下，也可切到“按 App”查找。
4. 如果列表没有它，点击向导首页“修复 Finder 扩展”，检查终端输出。注册确认后，仍需在系统设置中手动启用。
5. 在个人文件夹中的可写目录右键新建 TXT，确认菜单和动作都能工作。

普通 Finder 菜单无需辅助功能、输入监控或全磁盘访问授权。修复工具不会自动启用扩展或重启 Finder。

## Validation

- 47 core XCTest checks and 7 repair-flow checks passed.
- Universal arm64/x86_64 Release build; strict bundle signatures and all 9 minimum-version checks passed.
- Real Apple Silicon / macOS 27.2.1: registered and enabled the installed extension; created TXT files through Finder; hid and restored a menu action with verified app-to-extension synchronization.
- The DMG checksum was verified after packaging.

The build targets macOS 15+, but macOS 15 and Intel runtime were not tested. The package is ad-hoc signed, not Developer ID signed or Apple notarized. Use the per-app macOS opening flow only if you trust the source; do not disable global security protections.

The old unscoped `/Users/Shared/SuperRClick` fallback directory is not automatically migrated. Back up existing configuration before upgrading from an old local build. Do not migrate a stale pending-command queue. Update checking retains the upstream implementation; this fork package is installed manually.

## Assets

- `SuperRClick-Finder-Fix.dmg`: tested universal application.
- `finder-fix.patch`: source changes relative to upstream `f9b88ae`.
- `SHA256SUMS.txt`: hashes of the DMG and patch.
- GitHub's source archives contain the complete tagged source tree.
