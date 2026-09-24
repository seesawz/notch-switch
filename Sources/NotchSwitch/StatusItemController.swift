import AppKit
import Combine
import NotchKit

/// 菜单栏常驻入口（Agent App 的唯一可见入口）。
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {

    struct Callbacks {
        var togglePanel: () -> Void
        var showSettings: () -> Void
        var quit: () -> Void
    }

    private let statusItem: NSStatusItem
    private let menu = NSMenu()
    private let permissions: PermissionsModel
    private var callbacks: Callbacks?

    private let accessibilityItem = NSMenuItem(title: "辅助功能权限", action: nil, keyEquivalent: "")
    private let screenRecordingItem = NSMenuItem(title: "屏幕录制权限", action: nil, keyEquivalent: "")
    private var appearanceSubscription: AnyCancellable?

    init(permissions: PermissionsModel) {
        self.permissions = permissions
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        buildMenu()
        statusItem.menu = menu
        updateAppearance()

        // 权限没拿齐时用警告图标，让用户一眼看出「这东西还没法用」。
        // 订阅 PermissionsModel 的变更而不是自己再开一个 2s 轮询——
        // 轮询已经有（PermissionsModel 内部），这里只需要跟着状态变。
        // async 跳一拍：objectWillChange 是 willSet 语义，同步读还是旧值。
        appearanceSubscription = permissions.objectWillChange
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.updateAppearance() }
            }
    }

    func setCallbacks(_ callbacks: Callbacks) {
        self.callbacks = callbacks
    }

    private func buildMenu() {
        menu.autoenablesItems = false
        menu.delegate = self

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "开发版"
        let header = NSMenuItem(title: "NotchSwitch \(version)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        for item in [accessibilityItem, screenRecordingItem] {
            item.isEnabled = false
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let toggle = NSMenuItem(title: "展开 / 收起面板", action: #selector(togglePanel), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)

        let settings = NSMenuItem(title: "设置…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let quit = NSMenuItem(title: "退出 NotchSwitch", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
    }

    private func updateAppearance() {
        guard let button = statusItem.button else { return }
        let granted = permissions.allGranted
        let symbol = granted ? "menubar.rectangle" : "exclamationmark.triangle.fill"
        if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "NotchSwitch") {
            button.image = image
        } else {
            button.title = granted ? "◧" : "!"
        }
        button.toolTip = granted
            ? "NotchSwitch — 刘海窗口切换器"
            : "NotchSwitch 尚未完成授权，点这里处理"
    }

    /// 每次展开菜单时刷新状态，避免显示过期信息
    func menuNeedsUpdate(_ menu: NSMenu) {
        permissions.refresh()
        accessibilityItem.title = "辅助功能权限：\(permissions.accessibilityGranted ? "已授权" : "未授权")"
        screenRecordingItem.title = "屏幕录制权限：\(permissions.screenRecordingGranted ? "已授权" : "未授权")"

    }

    @objc private func togglePanel() { callbacks?.togglePanel() }
    @objc private func showSettings() { callbacks?.showSettings() }
    @objc private func quit() { callbacks?.quit() }
}
