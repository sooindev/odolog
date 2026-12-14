import Foundation

/// 앱이 위젯에 넘기는 다가오는 정비. 앱과 위젯 두 타깃이 같이 컴파일
/// 문구는 앱이 계정 언어·단위로 미리 만들어 둠. 위젯은 그리기만
nonisolated struct WidgetSnapshot: Codable, Sendable {
    /// 카드 제목("다가오는 정비")
    let title: String
    /// 목록이 비었을 때의 안내. 로그아웃이면 로그인 안내
    let emptyText: String
    /// 서버가 고른 급한 순서 그대로
    let items: [Item]

    nonisolated struct Item: Codable, Sendable, Hashable {
        let vehicleId: String
        let typeName: String
        /// 정비 종류 아이콘(SF Symbol). 옛 저장본에는 없음
        var symbol: String?
        let vehicleName: String
        /// 다음 시점(주행거리 또는 날짜). 날이 지나도 낡지 않는 값만
        let next: String
        /// 지남·곧 이름표. 둘 다 아니면 nil
        let tag: String?
        let overdue: Bool
    }

    /// 앱과 위젯이 같이 여는 저장소
    static let appGroup = "group.app.odolog.ios"
    private static let key = "odolog-widget-snapshot"

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.appGroup)?.set(data, forKey: Self.key)
    }

    /// 차량 하나 열기. 앱의 메일 링크와 같은 길
    static func url(for vehicleId: String) -> URL? {
        URL(string: "odolog://vehicles/\(vehicleId)")
    }
}
