import SwiftUI
import WidgetKit

@main
struct OdoLogWidgetBundle: WidgetBundle {
    var body: some Widget {
        UpcomingServiceWidget()
        RecordControl()
    }
}

/// 다가오는 정비. 앱이 저장소에 써 둔 것을 그리기만 함(서버에 묻지 않음 — 세션이 앱에 있음)
struct UpcomingServiceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "UpcomingService", provider: Provider()) { entry in
            UpcomingServiceWidgetView(snapshot: entry.snapshot)
                .containerBackground(WidgetColor.background, for: .widget)
        }
        .configurationDisplayName("다가오는 정비")
        .description("모든 차량에서 급한 정비부터 보여 줍니다.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

/// 날짜로 지나는 때마다 한 장. 새 내용은 앱이 reloadAllTimelines 로 부름
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        // 위젯 고르기 화면에서는 예시로
        completion(Entry(date: .now, snapshot: context.isPreview ? .sample : WidgetSnapshot.load()?.at(.now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date.now
        guard let snapshot = WidgetSnapshot.load() else {
            return completion(Timeline(entries: [Entry(date: now, snapshot: nil)], policy: .never))
        }
        let times = [now] + snapshot.changes(after: now)
        completion(Timeline(entries: times.map { Entry(date: $0, snapshot: snapshot.at($0)) }, policy: .never))
    }
}

/// 위젯 크기는 환경에서 읽어 넘김
struct UpcomingServiceWidgetView: View {
    let snapshot: WidgetSnapshot?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        UpcomingServiceView(snapshot: snapshot, family: family)
    }
}
