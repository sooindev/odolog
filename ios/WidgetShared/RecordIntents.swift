import AppIntents
import Foundation

/// 앱이 위젯·단축어에 넘기는 차량 목록. 홈 요약을 받을 때마다 앱이 씀(서버에 묻지 않음 — 세션이 앱에 있음)
nonisolated struct GarageVehicle: Codable, Sendable, Hashable {
    let id: String
    let name: String
    let plate: String
}

nonisolated enum Garage {
    private static let key = "odolog-garage-vehicles"

    static func load() -> [GarageVehicle] {
        guard let data = UserDefaults(suiteName: WidgetSnapshot.appGroup)?.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([GarageVehicle].self, from: data)) ?? []
    }

    static func save(_ vehicles: [GarageVehicle]) {
        guard let data = try? JSONEncoder().encode(vehicles) else { return }
        UserDefaults(suiteName: WidgetSnapshot.appGroup)?.set(data, forKey: key)
    }
}

/// 단축어·Siri·제어 센터에서 고르는 차
nonisolated struct VehicleEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "차"
    static let defaultQuery = VehicleQuery()

    let id: String
    let name: String
    let plate: String

    init(_ vehicle: GarageVehicle) {
        id = vehicle.id
        name = vehicle.name
        plate = vehicle.plate
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(plate)")
    }
}

nonisolated struct VehicleQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [VehicleEntity] {
        Garage.load().filter { identifiers.contains($0.id) }.map(VehicleEntity.init)
    }

    func suggestedEntities() async throws -> [VehicleEntity] {
        Garage.load().map(VehicleEntity.init)
    }
}

/// 새 기록 종류. 링크의 new= 값과 같은 이름
nonisolated enum RecordKind: String, AppEnum {
    case fuel, maintenance, expense

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "기록 종류"
    static let caseDisplayRepresentations: [RecordKind: DisplayRepresentation] = [
        .fuel: DisplayRepresentation(title: "주유", image: .init(systemName: "fuelpump")),
        .maintenance: DisplayRepresentation(title: "정비", image: .init(systemName: "wrench.and.screwdriver")),
        .expense: DisplayRepresentation(title: "지출", image: .init(systemName: "receipt")),
    ]

    var symbol: String {
        switch self {
        case .fuel: return "fuelpump"
        case .maintenance: return "wrench.and.screwdriver"
        case .expense: return "receipt"
        }
    }

    /// 버튼 이름. 앱 화면의 같은 동작과 같은 문구
    var actionTitle: LocalizedStringResource {
        switch self {
        case .fuel: return "주유 기록하기"
        case .maintenance: return "정비 기록하기"
        case .expense: return "지출 기록하기"
        }
    }
}

/// 차의 새 기록 폼 열기. 앱 아이콘 빠른 동작·탭 바 위 바와 같은 링크(odolog://vehicles/{id}?new=)로 엶
/// 차를 안 골랐으면 한 대일 때만 그 차, 여러 대면 Siri·단축어가 물음
struct NewRecordIntent: AppIntent {
    static let title: LocalizedStringResource = "새 기록 적기"
    static let description = IntentDescription("차를 골라 오도로그의 새 기록 폼을 바로 엽니다.")

    @Parameter(title: "기록 종류", default: .fuel)
    var kind: RecordKind

    @Parameter(title: "차")
    var vehicle: VehicleEntity?

    init() {}

    init(kind: RecordKind, vehicle: VehicleEntity? = nil) {
        self.kind = kind
        self.vehicle = vehicle
    }

    func perform() async throws -> some IntentResult & OpensIntent {
        let garage = Garage.load()
        let target: String
        if let vehicle {
            target = vehicle.id
        } else if garage.count == 1 {
            target = garage[0].id
        } else if garage.isEmpty {
            // 0대(또는 앱을 아직 안 열었음). 차량 탭에서 등록부터
            return .result(opensIntent: OpenURLIntent(URL(string: "odolog://vehicles")!))
        } else {
            throw $vehicle.needsValueError()
        }
        let url = URL(string: "odolog://vehicles/\(target)?new=\(kind.rawValue)")!
        return .result(opensIntent: OpenURLIntent(url))
    }
}

/// 제어 센터·잠금 화면·동작 버튼에 넣을 때 고르는 것
struct RecordControlConfiguration: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "새 기록 적기"

    @Parameter(title: "기록 종류", default: .fuel)
    var kind: RecordKind

    @Parameter(title: "차")
    var vehicle: VehicleEntity?

    init() {}
}
