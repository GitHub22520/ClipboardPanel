# ClipboardPanel

ClipboardPanel 是一个 macOS 剪贴板历史面板应用（菜单栏常驻 + 全局快捷键呼出），基于 Swift Package Manager 构建，目标系统为 macOS 13+。

## 主要功能

- 监听系统剪贴板并保存历史记录
- 支持纯文本与富文本/图片/文件等内容预览
- 全局快捷键呼出面板，键盘快速检索与恢复
- 支持历史条数、保留策略、存储模式等设置
- 支持敏感文本过滤（可开关）
- 支持清空历史、恢复默认设置

## 项目结构

- `Sources/ClipboardPanel`: 应用入口与生命周期
- `Sources/ClipboardPanelKit`: 核心能力（存储、监听、热键、UI、设置）
- `Scripts`: 构建、签名、公证、安装包脚本
- `Tests/ClipboardPanelTests`: 单元测试

## 开发与运行

### 1) 本地运行

```bash
swift run ClipboardPanel
```

或使用脚本：

```bash
bash Scripts/run-dev.sh
```

### 2) Release 构建

```bash
swift build -c release
```

或生成 .app：

```bash
bash Scripts/build-app.sh
```

默认输出：`.build/App/ClipboardPanel.app`

### 3) 签名 / 公证 / 安装包

- 应用签名：`bash Scripts/sign-app.sh <app-path> <developer-id-application>`
- 提交公证：`bash Scripts/notarize-app.sh <app-path> <notary-profile>`
- 生成 pkg：`bash Scripts/create-installer.sh <app-path> <output-pkg> [developer-id-installer]`
- 分发校验：`bash Scripts/validate-distribution.sh <app-path>`

## 安全性检查（2026-04-03）

本次检查覆盖：静态代码扫描、存储策略审阅、打包签名流程审阅。

### 已实现的安全控制

- 敏感内容过滤：检测私钥/JWT/常见 Token、Secret、Password 模式并拒绝入库
- 历史落盘加密：使用 AES-GCM 加密，密钥由 Keychain 管理
- 文件权限收紧：落盘文件设置为 `0600`
- 载荷大小限制：单次捕获总载荷上限为 8MB，降低超大对象导致的风险
- 数据去重与保留策略：支持保留期限与历史数量限制

### 静态扫描结果

- 在 `Sources` 目录未发现显式网络访问 API（如 URLSession）
- 未发现命令执行相关 API（如 Process/NSTask/system）
- 未发现脚本中硬编码账号密码；公证流程采用 Keychain profile 方式

### 风险与建议

- 当前 Info.plist 未体现沙盒/权限细化声明，建议按发布渠道（App Store/非商店）补充最小权限策略
- 由于应用本质读取剪贴板，仍存在用户复制敏感信息被捕获的固有风险
- 建议默认开启敏感过滤并在设置页显著提示隐私影响

## 系统占用评估（2026-04-03）

### 构建与磁盘占用

- Release 可执行文件大小：约 1.2 MB
- App 包大小：约 3.1 MB
- 当前 `.build` 总目录约 783 MB（包含编译缓存，属开发期正常）

### 运行期开销设计（代码层）

- 剪贴板轮询间隔：活跃期 0.35s，空闲期 1.2s（连续空闲 5 次后降频）
- 历史条数范围：5~50，默认 10
- 富内容捕获存在 8MB 上限，可有效控制单条内存峰值

### 运行期实测说明

在当前命令行会话中直接拉起 GUI 进程时触发 trace trap，无法稳定采集 RSS/CPU 快照。
建议在桌面会话中复测：

```bash
# 启动应用
open .build/App/ClipboardPanel.app

# 观察资源占用（示例）
ps -Ao pid,rss,%cpu,etime,comm | grep ClipboardPanel
vmmap $(pgrep -x ClipboardPanel | head -n 1) | head -n 40
```

## 测试状态说明

本次在当前 CLI 工具链执行 `swift test` 时出现 `no such module 'XCTest'` 环境错误。
这属于测试运行环境问题，不代表业务逻辑断言失败。建议在 Xcode 或完整 Apple toolchain 环境中执行测试。