import Combine
import Foundation
import NotchKit
import ServiceManagement

/// 应用偏好统一从这里读写；修改后由订阅方即时应用。
@MainActor
final class AppSettings: ObservableObject {

    /// 无刘海屏幕上是否仍在「屏幕顶部中央」悬停触发热区。
    /// 有刘海的屏幕不受影响；关闭只停用悬停，菜单栏的「展开 / 收起」始终可用。
    @Published private(set) var hoverWithoutNotch: Bool
    /// 鼠标离开热区后，面板收起前的等待时间。
    @Published private(set) var collapseDelay: Double
    /// 展开时一屏容纳的卡片数。
    @Published private(set) var visibleCardCount: Int
    /// 登录项由 macOS 管理，不另存一份容易与系统状态不一致的偏好。
    @Published private(set) var launchAtLogin = false
    @Published private(set) var launchAtLoginNeedsApproval = false
    @Published private(set) var launchAtLoginError: String?

    private static let hoverWithoutNotchKey = "NotchSwitch.hoverWithoutNotch"
    private static let collapseDelayKey = "NotchSwitch.collapseDelay"
    private static let visibleCardCountKey = "NotchSwitch.visibleCardCount"

    init() {
        // 先注册默认值再读：bool(forKey:) 对未写入过的键返回 false，不能靠它表达「默认开」
        UserDefaults.standard.register(defaults: [
            Self.hoverWithoutNotchKey: true,
            Self.collapseDelayKey: 0.24,
            Self.visibleCardCountKey: 4,
        ])
        hoverWithoutNotch = UserDefaults.standard.bool(forKey: Self.hoverWithoutNotchKey)
        collapseDelay = min(max(UserDefaults.standard.double(forKey: Self.collapseDelayKey), 0.10), 0.80)
        visibleCardCount = min(max(UserDefaults.standard.integer(forKey: Self.visibleCardCountKey), 3), 6)
        refreshLaunchAtLoginStatus()
    }

    func setHoverWithoutNotch(_ value: Bool) {
        guard value != hoverWithoutNotch else { return }
        hoverWithoutNotch = value
        UserDefaults.standard.set(value, forKey: Self.hoverWithoutNotchKey)
        Log.app.notice("无刘海屏幕顶部触发 → \(value ? "开" : "关", privacy: .public)")
    }

    func setCollapseDelay(_ value: Double) {
        let value = min(max(value, 0.10), 0.80)
        guard value != collapseDelay else { return }
        collapseDelay = value
        UserDefaults.standard.set(value, forKey: Self.collapseDelayKey)
        Log.app.notice("面板离开后收起延迟 → \(value, privacy: .public) 秒")
    }

    func setVisibleCardCount(_ value: Int) {
        let value = min(max(value, 3), 6)
        guard value != visibleCardCount else { return }
        visibleCardCount = value
        UserDefaults.standard.set(value, forKey: Self.visibleCardCountKey)
        Log.app.notice("每屏显示窗口数 → \(value, privacy: .public)")
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refreshLaunchAtLoginStatus()
            if launchAtLogin != enabled {
                launchAtLoginError = "macOS 未确认登录项状态，请在系统设置中检查 NotchSwitch。"
            }
        } catch {
            launchAtLoginError = "无法更新登录项：\(error.localizedDescription)"
            refreshLaunchAtLoginStatus()
            Log.app.error("更新登录启动项失败: \(error.localizedDescription, privacy: .public)")
        }
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    func refreshLaunchAtLoginStatus() {
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled || status == .requiresApproval
        launchAtLoginNeedsApproval = status == .requiresApproval
    }
}
