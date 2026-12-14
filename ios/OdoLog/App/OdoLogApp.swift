import SwiftUI
import UserNotifications

@main
struct OdoLogApp: App {
    @State private var auth = AuthStore()
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// 알림 대리자. 알림을 눌러 켜진 경우도 받으려면 기동 중에 걸어야 함
    private let reminderDelegate = ServiceReminderDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = reminderDelegate
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(auth)
        }
    }
}
