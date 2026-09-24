import AppKit
import SwiftUI

struct SettingsView: View {

    enum Section: String, CaseIterable, Identifiable {
        case general = "通用"
        case permissions = "权限"
        case about = "关于"

        var id: Self { self }

        var symbol: String {
            switch self {
            case .general: "slider.horizontal.3"
            case .permissions: "hand.raised"
            case .about: "info.circle"
            }
        }
    }

    @ObservedObject var permissions: PermissionsModel
    @ObservedObject var settings: AppSettings
    let initialSection: Section
    let onRelaunch: () -> Void
    let onShowDebug: () -> Void

    @State private var section: Section
    @State private var hasNotchlessDisplay = false

    init(
        permissions: PermissionsModel,
        settings: AppSettings,
        initialSection: Section = .general,
        onRelaunch: @escaping () -> Void,
        onShowDebug: @escaping () -> Void
    ) {
        self.permissions = permissions
        self.settings = settings
        self.initialSection = initialSection
        self.onRelaunch = onRelaunch
        self.onShowDebug = onShowDebug
        _section = State(initialValue: initialSection)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            detail
        }
        .frame(minWidth: 780, minHeight: 560)
        .tint(Kimi.accent)
        .onAppear {
            refreshScreenConfiguration()
            settings.refreshLaunchAtLoginStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            refreshScreenConfiguration()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            settings.refreshLaunchAtLoginStatus()
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Image(systemName: "macwindow")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Kimi.accent)
                    .frame(width: 34, height: 34)
                    .background(Kimi.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text("NotchSwitch")
                        .font(.system(size: 13, weight: .semibold))
                    Text("设置")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 22)
            .padding(.bottom, 20)

            ForEach(Section.allCases) { item in
                Button {
                    section = item
                    if item == .general { settings.refreshLaunchAtLoginStatus() }
                } label: {
                    Label(item.rawValue, systemImage: item.symbol)
                        .font(.system(size: 13, weight: section == item ? .semibold : .regular))
                        .foregroundStyle(section == item ? Kimi.accent : Color.primary.opacity(0.78))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background {
                            if section == item {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Kimi.accent.opacity(0.10))
                            }
                        }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)
            }

            Spacer(minLength: 0)
        }
        .frame(width: 190)
        .background(Color(nsColor: .underPageBackgroundColor))
    }

    private var detail: some View {
        ScrollView {
            Group {
                switch section {
                case .general: generalPane
                case .permissions:
                    PermissionGuideView(permissions: permissions, onRelaunch: onRelaunch)
                case .about: aboutPane
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var generalPane: some View {
        VStack(alignment: .leading, spacing: 22) {
            paneHeader("通用", subtitle: "启动方式与面板的展开行为")

            settingsGroup("启动") {
                HStack(spacing: 14) {
                    settingIcon("power")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("登录时启动").font(.system(size: 13, weight: .medium))
                        Text("登录 Mac 后自动在菜单栏运行")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    Toggle("登录时启动", isOn: Binding(
                        get: { settings.launchAtLogin },
                        set: { settings.setLaunchAtLogin($0) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                }
                .padding(16)

                if settings.launchAtLoginNeedsApproval || settings.launchAtLoginError != nil {
                    Divider().padding(.leading, 16)
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: settings.launchAtLoginError == nil ? "info.circle" : "exclamationmark.triangle")
                            .foregroundStyle(settings.launchAtLoginError == nil ? Color.orange : Color.red)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(settings.launchAtLoginError ?? "请在系统设置的“登录项”中允许 NotchSwitch。")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Button("打开登录项设置", action: settings.openLoginItemsSettings)
                                .controlSize(.small)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                }
            }

            settingsGroup("面板") {
                if hasNotchlessDisplay {
                    HStack(spacing: 14) {
                        settingIcon("dot.scope")
                        VStack(alignment: .leading, spacing: 4) {
                            Text("顶部中央悬停触发").font(.system(size: 13, weight: .medium))
                            Text("无刘海屏幕（如外接显示器）上，在菜单栏中央悬停时展开面板")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 12)
                        Toggle("顶部中央悬停触发", isOn: Binding(
                            get: { settings.hoverWithoutNotch },
                            set: { settings.setHoverWithoutNotch($0) }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                    }
                    .padding(16)
                    Divider().padding(.leading, 16)
                }

                HStack(spacing: 14) {
                    settingIcon("rectangle.split.3x1")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("每屏显示卡片数").font(.system(size: 13, weight: .medium))
                        Text("窗口更多时可横向滚动查看")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    Picker("每屏显示卡片数", selection: Binding(
                        get: { settings.visibleCardCount },
                        set: { settings.setVisibleCardCount($0) }
                    )) {
                        ForEach(3...6, id: \.self) { count in
                            Text("\(count) 张").tag(count)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 184)
                }
                .padding(16)
                Divider().padding(.leading, 16)

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        settingIcon("timer")
                        VStack(alignment: .leading, spacing: 4) {
                            Text("离开后收起").font(.system(size: 13, weight: .medium))
                            Text("鼠标离开触发区域后，等待一段时间再收起面板")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        Text(String(format: "%.2f 秒", settings.collapseDelay))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(width: 58, alignment: .trailing)
                    }

                    Slider(value: Binding(
                        get: { settings.collapseDelay },
                        set: { settings.setCollapseDelay($0) }
                    ), in: 0.10...0.80, step: 0.02) {
                        Text("离开后收起延迟")
                    } minimumValueLabel: {
                        Text("快").font(.system(size: 10)).foregroundStyle(.tertiary)
                    } maximumValueLabel: {
                        Text("慢").font(.system(size: 10)).foregroundStyle(.tertiary)
                    }
                    .accessibilityValue(String(format: "%.2f 秒", settings.collapseDelay))
                }
                .padding(16)
            }

            Text("更改会立即生效，并在下次启动后保留。")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
    }

    private var aboutPane: some View {
        VStack(alignment: .leading, spacing: 22) {
            paneHeader("关于", subtitle: "应用信息与辅助工具")

            settingsGroup("NotchSwitch") {
                infoRow(icon: "tag", title: "版本", value: appVersion)
            }

            settingsGroup("支持") {
                HStack(spacing: 14) {
                    settingIcon("waveform.path.ecg")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("诊断信息").font(.system(size: 13, weight: .medium))
                        Text("查看屏幕、窗口、权限和面板运行状态")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("打开调试面板", action: onShowDebug)
                        .controlSize(.small)
                }
                .padding(16)
            }
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "开发版本"
    }

    private func refreshScreenConfiguration() {
        hasNotchlessDisplay = NSScreen.screens.contains { $0.notchFrame == nil }
    }

    private func paneHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 23, weight: .semibold))
            Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .padding(.bottom, 2)
    }

    private func settingsGroup<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 2)
            VStack(spacing: 0, content: content)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5)
                }
        }
    }

    private func settingIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Color.primary.opacity(0.78))
            .frame(width: 30, height: 30)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 14) {
            settingIcon(icon)
            Text(title).font(.system(size: 13, weight: .medium))
            Spacer()
            Text(value).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .padding(16)
    }
}
