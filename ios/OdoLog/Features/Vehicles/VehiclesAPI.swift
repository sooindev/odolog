import Foundation

/// 백엔드 vehicle DTO 대응
nonisolated struct VehicleResponse: Decodable, Identifiable, Hashable {
    /// 공개 id(12자)
    let id: String
    let plateNumber: String
    let manufacturer: String
    let modelName: String
    /// 예전 데이터는 null 가능
    let modelYear: Int?
    let odometer: Int
    /// 차체 색 이름(WHITE…). 모르면 null. 모르는 값도 문자열 그대로
    let color: String?
    /// 목록 조회에서만 채움
    let overdueServiceCount: Int?
    let dueSoonServiceCount: Int?

    var displayName: String { "\(manufacturer) \(modelName)" }
}

nonisolated struct VehicleRegisterRequest: Encodable {
    let plateNumber: String
    let manufacturer: String
    let modelName: String
    let modelYear: Int
    /// 지금 계기판 값(km)
    let odometer: Int
    let color: String?
}

/// 부분 수정. 보낸 칸만
nonisolated struct VehicleUpdateRequest: Encodable {
    var plateNumber: String?
    var manufacturer: String?
    var modelName: String?
    var modelYear: Int?
    var color: String?
    /// 색 지우기. nil 과 "안 보냄" 을 가르려고 따로
    var clearColor: Bool?
}

nonisolated struct UpdateOdometerRequest: Encodable {
    let odometer: Int
    /// 감소 허용. 자릿수 오타 정정 때만
    let force: Bool?
}

enum VehiclesAPI {
    static func list(page: Int, size: Int = 20) async throws(APIError) -> Page<VehicleResponse> {
        try await APIClient.shared.get("/api/vehicles?page=\(page)&size=\(size)")
    }

    static func fetch(_ id: String) async throws(APIError) -> VehicleResponse {
        try await APIClient.shared.get("/api/vehicles/\(id)")
    }

    static func register(_ request: VehicleRegisterRequest) async throws(APIError) -> VehicleResponse {
        try await APIClient.shared.post("/api/vehicles", body: request)
    }

    static func update(_ id: String, _ request: VehicleUpdateRequest) async throws(APIError) -> VehicleResponse {
        try await APIClient.shared.patch("/api/vehicles/\(id)", body: request)
    }

    static func updateOdometer(_ id: String, _ request: UpdateOdometerRequest) async throws(APIError) -> VehicleResponse {
        try await APIClient.shared.patch("/api/vehicles/\(id)/odometer", body: request)
    }

    static func delete(_ id: String) async throws(APIError) {
        try await APIClient.shared.send("DELETE", "/api/vehicles/\(id)")
    }
}
