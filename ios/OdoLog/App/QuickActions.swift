import SwiftUI
import UIKit

/// 앱 아이콘을 길게 눌러 여는 빠른 동작. 차량마다 새 기록 폼으로 바로
@Observable
final class QuickActions {
    static let shared = QuickActions()

    /// 눌린 동작의 링크. RootView 가 메일 링크와 같은 길로 엶
    var pendingURL: URL?
    /// 마지막 홈 요약의 차량. 탭 바 위 기록 적기 메뉴가 씀
    /// nil 은 아직 모름(요약을 받기 전)
    /// 기기에 남긴 마지막 값에서 시작. 연결 없이 켠 앱에서도 메뉴가 열리게
    private(set) var vehicles: [HomeSummary.VehicleLine]? = QuickActions.stored()

    private static let urlKey = "url"
    private static let storageKey = "odolog-quick-vehicles"
    /// 아이콘 메뉴에 보이는 상한(iOS 가 넷까지만 보임)
    private static let limit = 4

    func handle(_ item: UIApplicationShortcutItem) {
        guard let text = item.userInfo?[Self.urlKey] as? String, let url = URL(string: text) else { return }
        pendingURL = url
    }

    /// 홈 요약의 차량 목록으로 다시 만듦. 한 대면 주유·정비 둘, 여러 대면 차마다 주유
    static func update(_ vehicles: [HomeSummary.VehicleLine]) {
        shared.vehicles = vehicles
        UserDefaults.standard.set(try? JSONEncoder().encode(vehicles), forKey: storageKey)
        // 단축어·제어 센터가 고를 차. 위젯 확장은 서버에 묻지 않음
        Garage.save(vehicles.map { GarageVehicle(id: $0.id, name: "\($0.manufacturer) \($0.modelName)", plate: $0.plateNumber) })
        let fuel = vehicles.prefix(limit).map { item($0, .fuel) }
        let maintenance = vehicles.count == 1 ? [item(vehicles[0], .maintenance)] : []
        UIApplication.shared.shortcutItems = fuel + maintenance
    }

    /// 로그아웃·세션 끊김. 다른 계정의 차가 아이콘 메뉴에 남지 않게
    static func clear() {
        shared.vehicles = nil
        UserDefaults.standard.removeObject(forKey: storageKey)
        Garage.save([])
        UIApplication.shared.shortcutItems = []
    }

    private static func stored() -> [HomeSummary.VehicleLine]? {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode([HomeSummary.VehicleLine].self, from: data)
    }

    private static func item(_ vehicle: HomeSummary.VehicleLine, _ kind: AppRouter.NewRecord) -> UIApplicationShortcutItem {
        let fuel = kind == .fuel
        // 전기차는 같은 폼이 충전으로 열림
        let charge = fuel && vehicle.isElectric
        return UIApplicationShortcutItem(
            type: "app.odolog.ios.new-\(kind.rawValue)",
            localizedTitle: charge
                ? String(localized: "충전 기록하기", bundle: .app)
                : fuel ? String(localized: "주유 기록하기", bundle: .app) : String(localized: "정비 기록하기", bundle: .app),
            localizedSubtitle: "\(vehicle.modelName) · \(vehicle.plateNumber)",
            icon: UIApplicationShortcutIcon(systemImageName: charge ? "bolt.car" : fuel ? "fuelpump" : "wrench.and.screwdriver"),
            userInfo: [urlKey: "odolog://vehicles/\(vehicle.id)?new=\(kind.rawValue)" as NSString]
        )
    }
}

/// 빠른 동작을 받는 자리. SwiftUI 수명 주기에는 받을 곳이 없어 장면 대리자를 붙임
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        // 꺼져 있던 앱을 빠른 동작으로 켠 경우
        if let item = options.shortcutItem { QuickActions.shared.handle(item) }
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = QuickActionSceneDelegate.self
        return configuration
    }
}

/// 떠 있던 앱에서 누른 빠른 동작
final class QuickActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        QuickActions.shared.handle(shortcutItem)
        completionHandler(true)
    }
}
