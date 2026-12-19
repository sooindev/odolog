import Foundation
import Network
import Observation

/// 연결 없이 앱을 열었을 때 쓸 마지막 값. 로그아웃·세션 끊김이면 지움
enum OfflineCache {
    private static let userKey = "odolog-offline-user"
    private static let vehiclesKey = "odolog-offline-vehicles"

    static var user: UserResponse? {
        guard let data = UserDefaults.standard.data(forKey: userKey) else { return nil }
        return try? JSONDecoder().decode(UserResponse.self, from: data)
    }

    static func save(_ user: UserResponse) {
        UserDefaults.standard.set(try? JSONEncoder().encode(user), forKey: userKey)
    }

    /// 상세를 연 적이 없으면 마지막 홈 요약의 줄로(연식 없음)
    static func vehicle(_ id: String) -> VehicleResponse? {
        if let vehicle = vehicles[id] { return vehicle }
        return QuickActions.shared.vehicles?.first { $0.id == id }.map {
            VehicleResponse(
                id: $0.id, plateNumber: $0.plateNumber, manufacturer: $0.manufacturer, modelName: $0.modelName, modelYear: nil,
                odometer: $0.odometer, color: $0.color, powertrain: $0.powertrain,
                overdueServiceCount: nil, dueSoonServiceCount: nil,
                role: $0.ownerNickname == nil ? nil : "MEMBER", ownerNickname: $0.ownerNickname
            )
        }
    }

    /// 차량 상세·목록이 받을 때마다
    static func save(_ vehicle: VehicleResponse) {
        var all = vehicles
        all[vehicle.id] = vehicle
        UserDefaults.standard.set(try? JSONEncoder().encode(all), forKey: vehiclesKey)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: userKey)
        UserDefaults.standard.removeObject(forKey: vehiclesKey)
    }

    private static var vehicles: [String: VehicleResponse] {
        guard let data = UserDefaults.standard.data(forKey: vehiclesKey) else { return [:] }
        return (try? JSONDecoder().decode([String: VehicleResponse].self, from: data)) ?? [:]
    }
}

/// 기기의 연결 상태. 다시 연결되면 줄의 기록을 보냄
@Observable
final class Connectivity {
    static let shared = Connectivity()

    private(set) var isOnline = true
    private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = Self.handler()
        monitor.start(queue: DispatchQueue(label: "app.odolog.connectivity"))
    }

    /// 감시 큐에서 불리는 클로저. 기본 격리(메인)를 물려받으면 앱이 멈춤
    nonisolated private static func handler() -> @Sendable (NWPath) -> Void {
        { path in
            let online = path.status == .satisfied
            Task { @MainActor in
                if Connectivity.shared.isOnline != online { Connectivity.shared.isOnline = online }
            }
        }
    }
}
