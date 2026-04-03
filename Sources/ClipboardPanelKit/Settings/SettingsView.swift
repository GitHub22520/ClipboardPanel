import SwiftUI

public struct SettingsView: View {
    private enum SettingsTab: String, CaseIterable, Identifiable {
        case general
        case privacy
        case hotKey
        case maintenance

        var id: String { rawValue }

        var title: String {
            switch self {
            case .general:
                return "基础设置"
            case .privacy:
                return "隐私与安全"
            case .hotKey:
                return "全局热键"
            case .maintenance:
                return "维护"
            }
        }

        var symbolName: String {
            switch self {
            case .general:
                return "slider.horizontal.3"
            case .privacy:
                return "lock.shield"
            case .hotKey:
                return "keyboard"
            case .maintenance:
                return "trash"
            }
        }
    }

    @ObservedObject private var settingsStore: AppSettingsStore
    private let anchorResolver: PanelAnchorResolving
    @State private var selectedTab: SettingsTab = .general
    private let onClearHistory: () -> Void

    public init(
        settingsStore: AppSettingsStore,
        anchorResolver: PanelAnchorResolving,
        onClearHistory: @escaping () -> Void
    ) {
        self.settingsStore = settingsStore
        self.anchorResolver = anchorResolver
        self.onClearHistory = onClearHistory
    }

    public var body: some View {
        VStack(spacing: 0) {
            tabBar

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    contentView
                    Spacer(minLength: 0)
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 560, minHeight: 380)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var tabBar: some View {
        HStack(spacing: 12) {
            ForEach(SettingsTab.allCases) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: tab.symbolName)
                            .font(.system(size: 18, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(selectedTab == tab ? Color.accentColor : Color.secondary)
                    .frame(width: 88, height: 64)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(selectedTab == tab ? Color.accentColor.opacity(0.12) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    @ViewBuilder
    private var contentView: some View {
        switch selectedTab {
        case .general:
            generalSettingsView
        case .privacy:
            privacySettingsView
        case .hotKey:
            hotKeySettingsView
        case .maintenance:
            maintenanceSettingsView
        }
    }

    private var generalSettingsView: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsCard(title: "基础设置", description: "控制历史条数和剪切板内容的保存策略。") {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("历史条数")
                                .font(.system(size: 14, weight: .medium))
                            Text("当前保存最近 \(settingsStore.maxHistoryItems) 条")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        TextField(
                            "历史条数",
                            value: $settingsStore.maxHistoryItems,
                            format: .number
                        )
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 84)

                        Stepper(
                            "",
                            value: $settingsStore.maxHistoryItems,
                            in: AppSettingsStore.minimumHistoryCount...AppSettingsStore.maximumHistoryCount
                        )
                        .labelsHidden()
                    }

                    HStack(spacing: 8) {
                        Text("允许范围")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(AppSettingsStore.minimumHistoryCount) - \(AppSettingsStore.maximumHistoryCount)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("保存模式")
                            .font(.system(size: 14, weight: .medium))
                        Picker("保存模式", selection: $settingsStore.captureMode) {
                            ForEach(ClipboardCaptureMode.allCases) { mode in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title)
                                    Text(mode.detail)
                                }
                                .tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.radioGroup)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("面板出现位置")
                            .font(.system(size: 14, weight: .medium))
                        Picker("面板出现位置", selection: $settingsStore.panelAnchorMode) {
                            ForEach(PanelPresentationAnchorMode.allCases) { mode in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title)
                                    Text(mode.detail)
                                }
                                .tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.radioGroup)

                        if settingsStore.panelAnchorMode == .textInsertionPoint {
                            Text(anchorResolver.canReadTextInsertionPoint
                                 ? "已获得辅助功能权限，面板会优先跟随当前文本插入点。"
                                 : "当前未获得辅助功能权限，无法读取文本插入点位置。此模式会自动回退到鼠标位置。你可以在“系统设置 > 隐私与安全性 > 辅助功能”中为本应用授权。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider()

                    Toggle(isOn: $settingsStore.showsHoverPreview) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("悬浮预览")
                                .font(.system(size: 14, weight: .medium))
                            Text("鼠标短暂停留在某条历史上时，显示一个紧凑的预览弹层。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                }
            }
        }
    }

    private var privacySettingsView: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsCard(title: "隐私与安全", description: "控制历史是否落盘、何时自动过期，以及是否跳过疑似敏感文本。") {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("历史存储方式")
                            .font(.system(size: 14, weight: .medium))
                        Picker("历史存储方式", selection: $settingsStore.storageMode) {
                            ForEach(ClipboardStorageMode.allCases) { mode in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title)
                                    Text(mode.detail)
                                }
                                .tag(mode)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.radioGroup)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("自动过期")
                            .font(.system(size: 14, weight: .medium))
                        Picker("自动过期", selection: $settingsStore.retentionPolicy) {
                            ForEach(ClipboardRetentionPolicy.allCases) { policy in
                                Text(policy.title).tag(policy)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(width: 180)
                    }

                    Divider()

                    Toggle(isOn: $settingsStore.filtersSensitiveText) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("跳过疑似敏感文本")
                                .font(.system(size: 14, weight: .medium))
                            Text("默认会忽略私钥、JWT、常见 Token / Secret / Password 格式，降低误存风险。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                }
            }
        }
    }

    private var hotKeySettingsView: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsCard(title: "全局热键", description: "修改呼出剪切板面板的快捷键。设置后会立即生效。") {
                VStack(alignment: .leading, spacing: 12) {
                    HotKeyRecorderView(hotKey: $settingsStore.hotKey)

                    Divider()

                    HStack {
                        Text("当前快捷键")
                            .font(.system(size: 14, weight: .medium))
                        Spacer()
                        Text(settingsStore.hotKeyDisplayString)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
    }

    private var maintenanceSettingsView: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsCard(title: "维护", description: "对当前应用保存的剪切历史执行清理或恢复默认设置。") {
                VStack(alignment: .leading, spacing: 12) {
                    Button("清空历史") {
                        onClearHistory()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("恢复默认设置") {
                        settingsStore.reset()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private func settingsCard<Content: View>(
        title: String,
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))

            Text(description)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)

            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }
}
