import Foundation
import WidgetKit

/// 홈 요약의 다가오는 정비를 위젯 저장소에 씀. 알림 예약과 같은 때에 부름
enum WidgetSync {
    /// 로그아웃마다 오름. 그 전에 보낸 조회가 늦게 와서 앞 계정의 차를 다시 쓰지 않게
    private static var generation = 0

    static func refresh(for user: UserResponse) async {
        let started = generation
        // 실패하면 이전 내용 유지(오프라인으로 켜도 위젯이 비지 않게)
        guard let summary = try? await SummaryAPI.fetch(), started == generation else { return }
        // 같은 요약으로 아이콘 빠른 동작도
        QuickActions.update(summary.vehicles)
        let f = Formatter(user: user)
        let services = summary.upcoming.map { item in
            WidgetSnapshot.Item(
                vehicleId: item.vehicleId,
                typeName: ServiceType.name(of: item.type),
                symbol: ServiceType(rawValue: item.type)?.symbol,
                vehicleName: item.vehicleName,
                next: item.nextText(f),
                tag: item.overdue ? String(localized: "지남", bundle: .app)
                    : item.dueSoon ? String(localized: "곧", bundle: .app) : nil,
                overdue: item.overdue,
                overdueFrom: item.nextDate.flatMap { DateOnly.date(from: $0, timeZone: f.timeZone) },
                overdueTag: String(localized: "지남", bundle: .app)
            )
        }
        // 일정은 마감일 다음 날 0시부터 지남(서버와 같은 판정)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = f.timeZone
        let renewals = summary.renewals.map { item in
            WidgetSnapshot.Item(
                vehicleId: item.vehicleId,
                typeName: RenewalKind.title(kind: item.kind, name: item.name),
                symbol: RenewalKind(rawValue: item.kind)?.symbol,
                vehicleName: item.vehicleName,
                next: String(localized: "마감 \(f.date(item.dueDate))", bundle: .app).unbroken,
                tag: item.overdue ? String(localized: "지남", bundle: .app)
                    : item.dueSoon ? String(localized: "곧", bundle: .app) : nil,
                overdue: item.overdue,
                overdueFrom: DateOnly.date(from: item.dueDate, timeZone: f.timeZone)
                    .flatMap { calendar.date(byAdding: .day, value: 1, to: $0) },
                overdueTag: String(localized: "지남", bundle: .app)
            )
        }
        let snapshot = WidgetSnapshot(
            title: renewals.isEmpty
                ? String(localized: "다가오는 정비", bundle: .app)
                : String(localized: "다가오는 일", bundle: .app),
            emptyText: summary.vehicleCount == 0
                ? String(localized: "차량을 등록하면 다가오는 정비가 여기에\u{00A0}보입니다.", bundle: .app)
                : String(localized: "정비 기록을 하나 적으면 다음 교환 시점을 여기서 알려\u{00A0}드립니다.", bundle: .app),
            items: merged(services: services, renewals: renewals)
        )
        write(snapshot)
    }

    /// 지남 → 곧 → 나머지. 같은 무리 안에서는 정비(서버의 급한 순) 먼저, 일정(마감 순) 나중
    private static func merged(services: [WidgetSnapshot.Item], renewals: [WidgetSnapshot.Item]) -> [WidgetSnapshot.Item] {
        let all = services + renewals
        return all.filter(\.overdue) + all.filter { !$0.overdue && $0.tag != nil } + all.filter { !$0.overdue && $0.tag == nil }
    }

    /// 로그아웃·세션 끊김. 다른 계정의 차가 홈 화면에 남지 않게
    static func clear() {
        generation += 1
        write(WidgetSnapshot(
            title: String(localized: "다가오는 정비", bundle: .app),
            emptyText: String(localized: "오도로그에 로그인하면 다가오는 정비가 여기에\u{00A0}보입니다.", bundle: .app),
            items: []
        ))
    }

    private static func write(_ snapshot: WidgetSnapshot) {
        snapshot.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

extension HomeSummary.UpcomingService {
    /// 다음 시점(주행거리 또는 날짜). 홈 카드와 위젯 공용
    func nextText(_ f: Formatter) -> String {
        var parts: [String] = []
        if let km = nextOdometer { parts.append(f.distance(km).unbroken) }
        if let date = nextDate { parts.append(f.date(date).unbroken) }
        // "또는" 을 뒤 값에 붙임. 넘치면 "또는 2027. 1. 1." 이 통째로 다음 줄로
        let or = String(localized: " 또는 ", bundle: .app)
        let separator = or.hasSuffix(" ") ? String(or.dropLast()) + "\u{00A0}" : or
        let next = String(localized: "다음 \(parts.joined(separator: separator))", bundle: .app)
        guard let estimatedDate else { return next }
        return next + " · " + String(localized: "예상 \(f.date(estimatedDate))", bundle: .app).unbroken
    }
}
