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
        var tag: String?
        var overdue: Bool
        /// 날짜로 지나게 되는 때(사용자 시간대의 그날 0시). 위젯이 앱 없이 지남으로 바꾸는 기준
        var overdueFrom: Date?
        /// 그때 달 이름표(계정 언어)
        var overdueTag: String?

        /// 그 시각의 모습. 지남만 스스로 바꿈(곧의 기준은 서버만 앎)
        func at(_ date: Date) -> Item {
            guard !overdue, let from = overdueFrom, date >= from else { return self }
            var copy = self
            copy.overdue = true
            copy.tag = overdueTag ?? tag
            return copy
        }
    }

    /// 그 시각의 모습
    func at(_ date: Date) -> WidgetSnapshot {
        WidgetSnapshot(title: title, emptyText: emptyText, items: items.map { $0.at(date) })
    }

    /// 이름표가 바뀌는 앞으로의 시각들. 위젯 타임라인의 칸
    func changes(after date: Date) -> [Date] {
        Set(items.compactMap { $0.overdue ? nil : $0.overdueFrom }.filter { $0 > date }).sorted()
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
