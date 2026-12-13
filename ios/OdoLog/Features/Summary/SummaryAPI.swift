import Foundation

/// 홈 요약. 백엔드 summary DTO 대응, 계산은 서버
nonisolated struct HomeSummary: Decodable {
    let vehicleCount: Int
    let totalOdometer: Int
    let recordCount: Int
    let currency: String
    let otherCurrencyRecordCount: Int
    let totalCost: Int
    let maintenanceCost: Int
    let fuelCost: Int
    let monthly: [MonthlyCost]
    let byType: [TypeCost]
    let vehicles: [VehicleLine]
    let recent: [RecentActivity]
    let upcoming: [UpcomingService]
    let upcomingTotal: Int

    nonisolated struct MonthlyCost: Decodable, Identifiable {
        /// YYYY-MM
        let month: String
        let cost: Int
        let maintenanceCost: Int
        let fuelCost: Int
        let count: Int
        var id: String { month }
    }

    nonisolated struct TypeCost: Decodable, Identifiable {
        let type: String
        let cost: Int
        let count: Int
        /// 금액을 적은 건수. 0 이면 cost 의 0 은 모름
        let pricedCount: Int
        var id: String { type }
    }

    nonisolated struct VehicleLine: Decodable, Identifiable {
        let id: String
        let plateNumber: String
        let manufacturer: String
        let modelName: String
        let odometer: Int
        let maintenanceCount: Int
        let lastServiceDate: String?
        let averageEfficiency: Double?
        let overdueServiceCount: Int
        let dueSoonServiceCount: Int
    }

    nonisolated struct RecentActivity: Decodable, Identifiable {
        /// MAINTENANCE · FUEL
        let kind: String
        let recordId: String
        let date: String
        let vehicleId: String
        let vehicleName: String
        let cost: Int?
        let currency: String
        let type: String?
        let liters: Double?
        var id: String { kind + recordId }
    }

    nonisolated struct UpcomingService: Decodable, Identifiable {
        let vehicleId: String
        let vehicleName: String
        let type: String
        let overdue: Bool
        let dueSoon: Bool
        /// 지났으면 음수
        let remainingKm: Int?
        let remainingDays: Int?
        let nextOdometer: Int?
        let nextDate: String?
        var id: String { vehicleId + type }
    }
}

enum SummaryAPI {
    static func fetch() async throws(APIError) -> HomeSummary {
        try await APIClient.shared.get("/api/summary")
    }
}
