# Finder 安装与配置修复验证

基线：`f9b88ae`。本地分支：`codex/fix-finder-registration`。

用户反馈：系统设置的 Finder 扩展列表里找不到 SuperRClick。本机开始时未发现已安装的 SuperRClick 或 PlugInKit 注册条目，因此未检查到用户之前使用的故障二进制。

## 修改

- 向导先检查安装位置和内嵌扩展是否存在，分别给出可操作提示。
- 增加“修复 Finder 扩展”：显式打开 Terminal 工具。工具检查 App/扩展身份、签名及扩展沙盒 entitlement，刷新 LaunchServices 和 PlugInKit 注册，并重查实际安装路径。命令返回 0 本身不算注册成功。
- 修复工具不更改用户启用状态、不重启 Finder；注册后打开系统设置。
- 向导切换步骤时刷新状态，首页可滚动，避免较长诊断说明裁切。
- 打包检查增加 Finder 扩展沙盒 entitlement 及可执行修复工具校验。
- 修复 App Group 返回 URL 但不能写入时未真正回退的问题。本地回退目录为 `/Users/Shared/SuperRClick-<uid>`，主 App 与 Finder 扩展共用，校验所有者和 0700 权限。有效 App Group 仍优先使用。

## 实测

环境：Apple Silicon，macOS 27.2.1 (26B131)，Swift 6.4.2。

- Release 的 arm64/x86_64 构建成功。
- 47 项核心 XCTest 通过，含不可写 App Group 的实际文件权限回归检查。
- 7 项修复流程测试通过，覆盖假成功、另一安装副本、错误身份、签名失败、缺少沙盒和扩展文件。测试使用临时副本及假系统服务，未修改系统注册。
- App、扩展、框架严格递归验签通过；三项双架构最低版本检查全部通过（9 项）。
- 安装至 `/Applications/SuperRClick.app`，实际修复脚本确认该安装路径已注册。PlugInKit 最终返回 `+` 条目。
- 本机原生扩展管理界面将第三方 Finder Sync 显示在“文件提供程序”下。已启用 SuperRClick；其他扩展开关未修改。
- 真正的 Finder 文件夹空白右键菜单出现；新建 `Untitled.txt` 成功。
- 最终版本再次新建 `Untitled 1.txt` 成功，没有覆盖首次文件。
- 主 App 隐藏“拷贝完整路径”后，Finder 新菜单不再显示此动作；恢复后重新出现。设置测试已恢复原值，未执行复制动作。
- 最终版本主界面显示“Finder 扩展已启用”，此前配置保存警告消失，向导已完成。
- 没有新增辅助功能、输入监控或全磁盘访问授权，没有重启 Finder。

## 边界

macOS 15 和 Intel 真机运行未测试。安装包采用与上游预览版一致的 ad-hoc 签名，没有 Developer ID 公证。未向上游推送、创建 PR 或发布 release。

旧的无用户后缀 `/Users/Shared/SuperRClick` 回退目录未自动迁移；本机开始时没有该旧配置。已有旧版配置的设备应先备份并迁移配置 JSON，不应迁移旧的待执行命令队列。
