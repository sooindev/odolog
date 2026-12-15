import SwiftUI
import UserNotifications

/// 정비 예정일 로컬 알림. 서버가 준 다음 정비 날짜로 이 기기에 예약
/// 주행거리 기준은 서버의 예상 날(하루 평균)이 있을 때만, 문구에 예상이라고 밝힘
/// 날짜로 돌아오는 일(정기검사·보험 만기)의 마감도 같은 때에
enum ServiceReminders {
    /// 켜고 끄기. 계정이 아니라 이 기기 설정(테마와 같음)
    static let storageKey = "odolog-service-reminders"

    /// 이 접두사의 예약만 우리 것. 다시 예약할 때 이것만 지움
    private static let prefix = "odolog.service."

    /// iOS 가 앱 하나에 남겨 두는 예약은 64개까지. 가까운 것부터
    private static let maxPending = 60

    /// 알림 시각(사용자 시간대의 오전 9시)
    private static let hour = 9

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: storageKey)
    }

    private static var running: Task<Void, Never>?

    /// 로그아웃마다 오름. 그 전에 시작한 예약이 끝난 뒤에 다른 계정의 차를 남기지 않게
    private static var generation = 0

    /// 켜져 있으면 모든 차량의 예정일로 다시 예약. 조회가 하나라도 실패하면 이전 예약 유지
    static func refresh(for user: UserResponse) async {
        running?.cancel()
        let started = generation
        let task = Task {
            guard isEnabled else { return await removeOurs() }
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            guard status == .authorized || status == .provisional else { return }
            guard let requests = try? await buildRequests(for: user), !Task.isCancelled, started == generation else { return }

            // 지우기를 마친 뒤에 넣음. 나란히 돌면 방금 넣은 예약까지 지움(같은 식별자)
            await removeOurs()
            let center = UNUserNotificationCenter.current()
            for request in requests where !Task.isCancelled && started == generation {
                try? await center.add(request)
            }
        }
        running = task
        await task.value
    }

    /// 로그아웃·세션 끊김·끄기. 다른 계정의 차가 알림으로 남지 않게
    static func clear() {
        generation += 1
        running?.cancel()
        running = nil
        Task { await removeOurs() }
    }

    /// 우리 접두사의 예약만 지움
    private static func removeOurs() async {
        let center = UNUserNotificationCenter.current()
        let ids = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// 권한 요청. 거절했으면 false
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    private enum Kind: String {
        case weekBefore = "week"
        case dueDay = "due"
    }

    private static func buildRequests(for user: UserResponse) async throws(APIError) -> [UNNotificationRequest] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: user.timeZone) ?? .current
        let now = Date()

        var pending: [(fire: Date, request: UNNotificationRequest)] = []
        for vehicle in try await allVehicles() {
            for next in try await MaintenanceAPI.nextServices(vehicle.id) where !next.overdue {
                // 예상 날은 날짜 기준보다 이를 때만 오므로 있으면 그쪽이 먼저
                let estimated = next.estimatedServiceDate != nil
                guard let due = (next.estimatedServiceDate ?? next.nextServiceDate).flatMap({ day($0, in: calendar) })
                else { continue }

                for kind in [Kind.weekBefore, .dueDay] {
                    let date = kind == .weekBefore ? calendar.date(byAdding: .day, value: -7, to: due) : due
                    guard let date else { continue }
                    var parts = calendar.dateComponents([.year, .month, .day], from: date)
                    parts.hour = hour
                    parts.timeZone = calendar.timeZone
                    guard let fire = calendar.date(from: parts), fire > now else { continue }

                    let request = UNNotificationRequest(
                        identifier: "\(prefix)\(vehicle.id).\(next.type).\(kind.rawValue)",
                        content: content(for: next, vehicle: vehicle, kind: kind, estimated: estimated),
                        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                    )
                    pending.append((fire, request))
                }
            }
            for renewal in try await RenewalsAPI.list(vehicle.id) where !renewal.overdue {
                guard let due = day(renewal.dueDate, in: calendar) else { continue }
                for kind in [Kind.weekBefore, .dueDay] {
                    let date = kind == .weekBefore ? calendar.date(byAdding: .day, value: -7, to: due) : due
                    guard let date else { continue }
                    var parts = calendar.dateComponents([.year, .month, .day], from: date)
                    parts.hour = hour
                    parts.timeZone = calendar.timeZone
                    guard let fire = calendar.date(from: parts), fire > now else { continue }

                    let request = UNNotificationRequest(
                        identifier: "\(prefix)\(vehicle.id).renewal.\(renewal.id).\(kind.rawValue)",
                        content: content(for: renewal, vehicle: vehicle, kind: kind),
                        trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                    )
                    pending.append((fire, request))
                }
            }
        }
        return pending.sorted { $0.fire < $1.fire }.prefix(maxPending).map(\.request)
    }

    /// 문구는 예약하는 순간의 화면 언어. 언어를 바꾸면 다시 예약
    private static func content(for next: NextServiceResponse, vehicle: VehicleResponse, kind: Kind,
                                estimated: Bool) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "\(ServiceType.name(of: next.type)) · \(vehicle.displayName)", bundle: .app)
        content.body = switch (kind, estimated) {
        case (.weekBefore, false): String(localized: "일주일 뒤가 정비\u{00A0}예정일입니다.", bundle: .app)
        case (.dueDay, false): String(localized: "오늘이 정비 예정일입니다.\n마쳤다면 기록을 남겨\u{00A0}주세요.", bundle: .app)
        // 주행거리 기준은 하루 평균으로 짐작한 날이라 예상이라고 밝힘
        case (.weekBefore, true): String(localized: "일주일쯤 뒤 정비 주행거리에 닿을 것으로\u{00A0}예상됩니다.", bundle: .app)
        case (.dueDay, true): String(localized: "오늘쯤 정비 주행거리에 닿을 것으로 예상됩니다.\n마쳤다면 기록을 남겨\u{00A0}주세요.", bundle: .app)
        }
        content.sound = .default
        content.threadIdentifier = vehicle.id
        content.userInfo = ["vehicleId": vehicle.id]
        return content
    }

    private static func content(for renewal: RenewalResponse, vehicle: VehicleResponse, kind: Kind) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "\(RenewalKind.title(kind: renewal.kind, name: renewal.name)) · \(vehicle.displayName)", bundle: .app)
        content.body = switch kind {
        case .weekBefore: String(localized: "일주일 뒤가\u{00A0}마감입니다.", bundle: .app)
        case .dueDay: String(localized: "오늘이 마감입니다.\n마쳤다면 차량 화면에서 했음을 눌러\u{00A0}주세요.", bundle: .app)
        }
        content.sound = .default
        content.threadIdentifier = vehicle.id
        content.userInfo = ["vehicleId": vehicle.id]
        return content
    }

    /// YYYY-MM-DD 를 그 시간대의 하루로
    private static func day(_ text: String, in calendar: Calendar) -> Date? {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    private static func allVehicles() async throws(APIError) -> [VehicleResponse] {
        var vehicles: [VehicleResponse] = []
        var page = 0
        while true {
            let result = try await VehiclesAPI.list(page: page, size: 100)
            vehicles += result.items
            guard result.hasNext else { return vehicles }
            page += 1
        }
    }
}

/// 알림을 누르면 그 차량 상세로. 앱이 떠 있어도 배너로 보임
nonisolated final class ServiceReminderDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        guard let id = response.notification.request.content.userInfo["vehicleId"] as? String,
              let url = URL(string: "odolog://vehicles/\(id)")
        else { return }
        // 메일 링크와 같은 길(RootView.onOpenURL). 앱이 막 켜진 경우에도 로그인 복구 뒤에 열림
        await MainActor.run { UIApplication.shared.open(url) }
    }
}
