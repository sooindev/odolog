import Foundation

/// 정비 종류. 백엔드 enum 과 같은 순서
enum ServiceType: String, CaseIterable, Identifiable {
    case engineOil = "ENGINE_OIL"
    case transmissionFluid = "TRANSMISSION_FLUID"
    case sparkPlug = "SPARK_PLUG"
    case timingBelt = "TIMING_BELT"
    case coolant = "COOLANT"
    case brakePad = "BRAKE_PAD"
    case brakeFluid = "BRAKE_FLUID"
    case tire = "TIRE"
    case tireRotation = "TIRE_ROTATION"
    case wheelAlignment = "WHEEL_ALIGNMENT"
    case airFilter = "AIR_FILTER"
    case cabinFilter = "CABIN_FILTER"
    case battery = "BATTERY"
    case wiper = "WIPER"
    case other = "OTHER"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .engineOil: return String(localized: "엔진오일", bundle: .app)
        case .transmissionFluid: return String(localized: "미션오일", bundle: .app)
        case .sparkPlug: return String(localized: "점화 플러그", bundle: .app)
        case .timingBelt: return String(localized: "타이밍 벨트", bundle: .app)
        case .coolant: return String(localized: "냉각수", bundle: .app)
        case .brakePad: return String(localized: "브레이크 패드", bundle: .app)
        case .brakeFluid: return String(localized: "브레이크액", bundle: .app)
        case .tire: return String(localized: "타이어", bundle: .app)
        case .tireRotation: return String(localized: "타이어 위치 교환", bundle: .app)
        case .wheelAlignment: return String(localized: "휠 얼라인먼트", bundle: .app)
        case .airFilter: return String(localized: "에어 필터", bundle: .app)
        case .cabinFilter: return String(localized: "에어컨 필터", bundle: .app)
        case .battery: return String(localized: "배터리", bundle: .app)
        case .wiper: return String(localized: "와이퍼", bundle: .app)
        case .other: return String(localized: "기타", bundle: .app)
        }
    }

    var symbol: String {
        switch self {
        case .engineOil, .transmissionFluid, .coolant, .brakeFluid: return "drop"
        case .sparkPlug: return "bolt"
        case .timingBelt: return "gearshape.2"
        case .brakePad: return "stop.circle"
        case .tire, .tireRotation, .wheelAlignment: return "circle.circle"
        case .airFilter, .cabinFilter: return "wind"
        case .battery: return "battery.75percent"
        case .wiper: return "cloud.rain"
        case .other: return "wrench.and.screwdriver"
        }
    }

    /// 서버 문자열의 화면 이름. 모르는 값은 그대로
    static func name(of raw: String) -> String {
        ServiceType(rawValue: raw)?.name ?? raw
    }
}

nonisolated struct MaintenanceRecordResponse: Decodable, Identifiable, Hashable {
    let id: String
    /// 문자열 그대로. 서버에 새 종류가 생겨도 해독 실패하지 않게
    let type: String
    let description: String?
    /// 통화의 최소 단위. 안 적었으면 null
    let cost: Int?
    let currency: String
    let serviceOdometer: Int?
    /// YYYY-MM-DD
    let serviceDate: String
}

nonisolated struct MaintenanceRecordRegisterRequest: Encodable {
    let type: String
    let description: String?
    /// 모르면 null. 0 은 "0원" 이라는 다른 뜻
    let cost: Int?
    let serviceOdometer: Int?
    let serviceDate: String
}

/// 부분 수정. 비움은 clear 플래그로(키 없음과 null 이 서버에 같게 도착)
nonisolated struct MaintenanceRecordUpdateRequest: Encodable {
    var type: String?
    var description: String?
    var cost: Int?
    var serviceOdometer: Int?
    var serviceDate: String?
    var clearCost: Bool?
    var clearServiceOdometer: Bool?
}

nonisolated struct NextServiceResponse: Decodable, Identifiable, Hashable {
    let type: String
    let lastServiceOdometer: Int?
    let nextServiceOdometer: Int?
    let lastServiceDate: String
    let nextServiceDate: String?
    let overdue: Bool
    let dueSoon: Bool
    let intervalKm: Int?
    let intervalMonths: Int?
    let customized: Bool
    let customIntervalKm: Int?
    let customIntervalMonths: Int?
    let defaultIntervalKm: Int?
    let defaultIntervalMonths: Int?
    /// 주행거리 기준에 닿을 예상 날. 하루 평균으로 서버가 계산, 날짜 기준보다 이를 때만
    let estimatedServiceDate: String?

    var id: String { type }
}

/// 전체 교체. 둘 다 null 이면 기본값
nonisolated struct ServiceIntervalRequest: Encodable {
    let intervalKm: Int?
    let intervalMonths: Int?

    // null 도 키로 보냄. 비운 칸이 "기본값으로" 라는 뜻
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(intervalKm, forKey: .intervalKm)
        try container.encode(intervalMonths, forKey: .intervalMonths)
    }

    private enum CodingKeys: String, CodingKey {
        case intervalKm, intervalMonths
    }
}

enum MaintenanceAPI {
    private static func base(_ vehicleId: String) -> String {
        "/api/vehicles/\(vehicleId)/maintenance-records"
    }

    static func list(_ vehicleId: String, page: Int, type: ServiceType?, size: Int = 20) async throws(APIError) -> Page<MaintenanceRecordResponse> {
        let filter = type.map { "&type=\($0.rawValue)" } ?? ""
        return try await APIClient.shared.get("\(base(vehicleId))?page=\(page)&size=\(size)\(filter)")
    }

    static func register(_ vehicleId: String, _ request: MaintenanceRecordRegisterRequest) async throws(APIError) -> MaintenanceRecordResponse {
        try await APIClient.shared.post(base(vehicleId), body: request)
    }

    static func update(_ vehicleId: String, _ recordId: String, _ request: MaintenanceRecordUpdateRequest) async throws(APIError) -> MaintenanceRecordResponse {
        try await APIClient.shared.patch("\(base(vehicleId))/\(recordId)", body: request)
    }

    static func delete(_ vehicleId: String, _ recordId: String) async throws(APIError) {
        try await APIClient.shared.send("DELETE", "\(base(vehicleId))/\(recordId)")
    }

    static func nextServices(_ vehicleId: String) async throws(APIError) -> [NextServiceResponse] {
        try await APIClient.shared.get("\(base(vehicleId))/next-services")
    }

    static func changeInterval(_ vehicleId: String, type: String, _ request: ServiceIntervalRequest) async throws(APIError) {
        try await APIClient.shared.send("PATCH", "\(base(vehicleId))/intervals/\(type)", json: request)
    }
}
