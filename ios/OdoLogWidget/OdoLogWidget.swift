import SwiftUI
import WidgetKit

@main
struct OdoLogWidgetBundle: WidgetBundle {
    var body: some Widget {
        UpcomingServiceWidget()
    }
}

/// 다가오는 정비. 앱이 저장소에 써 둔 것을 그리기만 함(서버에 묻지 않음 — 세션이 앱에 있음)
struct UpcomingServiceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "UpcomingService", provider: Provider()) { entry in
            UpcomingServiceView(snapshot: entry.snapshot)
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

/// 시간이 지나도 스스로 바뀌는 값이 없어 한 장만. 새 내용은 앱이 reloadAllTimelines 로 부름
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        // 위젯 고르기 화면에서는 예시로
        completion(Entry(date: .now, snapshot: context.isPreview ? .sample : WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry(date: .now, snapshot: WidgetSnapshot.load())], policy: .never))
    }
}

struct UpcomingServiceView: View {
    let snapshot: WidgetSnapshot?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let snapshot, let first = snapshot.items.first {
            switch family {
            case .systemMedium: medium(snapshot)
            case .accessoryRectangular: rectangular(first)
            default: small(snapshot.title, first)
            }
        } else {
            empty
        }
    }

    // 웹 카드 머리말과 같은 작은 눈썹
    private func eyebrow(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .foregroundStyle(WidgetColor.muted)
    }

    private func small(_ title: String, _ item: WidgetSnapshot.Item) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            eyebrow(title)
            Spacer(minLength: 0)
            if let tag = item.tag { TagView(text: tag, emphasized: item.overdue) }
            Text(item.typeName)
                .font(.headline)
                .foregroundStyle(WidgetColor.strong)
                .lineLimit(2)
            Text(item.vehicleName)
                .font(.caption)
                .foregroundStyle(WidgetColor.foreground)
                .lineLimit(1)
            Text(item.next)
                .font(.caption2)
                .foregroundStyle(WidgetColor.muted)
                .lineLimit(2)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetSnapshot.url(for: item.vehicleId))
    }

    private func medium(_ snapshot: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            eyebrow(snapshot.title)
            ForEach(snapshot.items.prefix(3), id: \.self) { item in
                Link(destination: WidgetSnapshot.url(for: item.vehicleId) ?? URL(string: "odolog://")!) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.typeName)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(WidgetColor.strong)
                            Text("\(item.vehicleName) · \(item.next)")
                                .font(.caption2)
                                .foregroundStyle(WidgetColor.muted)
                                .monospacedDigit()
                        }
                        .lineLimit(1)
                        Spacer(minLength: 4)
                        if let tag = item.tag { TagView(text: tag, emphasized: item.overdue) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // 잠금 화면. 시스템이 색을 정하므로 글자 굵기로만 위계
    private func rectangular(_ item: WidgetSnapshot.Item) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text([item.tag, item.typeName].compactMap { $0 }.joined(separator: " · "))
                .font(.headline)
            Text(item.vehicleName)
                .font(.caption)
            Text(item.next)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(WidgetSnapshot.url(for: item.vehicleId))
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 6) {
            if family != .accessoryRectangular {
                eyebrow(snapshot?.title ?? String(localized: "다가오는 정비"))
                Spacer(minLength: 0)
            }
            // 앱을 한 번도 안 열었으면 앱이 쓴 안내가 없음
            Text(snapshot?.emptyText ?? String(localized: "오도로그에 로그인하면 다가오는 정비가 여기에 보입니다."))
                .font(.caption)
                .foregroundStyle(WidgetColor.foreground)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// 지남은 채운 테두리, 곧은 옅은 테두리. 색이 아니라 대비로(앱 Tag 와 같은 규칙)
private struct TagView: View {
    let text: String
    let emphasized: Bool

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .foregroundStyle(emphasized ? WidgetColor.onPrimary : WidgetColor.foreground)
            .background(Capsule().fill(emphasized ? WidgetColor.primary : .clear))
            .overlay(Capsule().strokeBorder(emphasized ? .clear : WidgetColor.borderStrong))
    }
}

/// 앱 Odo 토큰 중 위젯이 쓰는 것만. 앱 Tokens.swift 를 바꾸면 같이
enum WidgetColor {
    static let background = dynamic(UIColor(red: 0xF4 / 255, green: 0xF4 / 255, blue: 0xF6 / 255, alpha: 1),
                                    UIColor(red: 0x17 / 255, green: 0x17 / 255, blue: 0x1A / 255, alpha: 1))
    static let strong = dynamic(.black.withAlphaComponent(0.88), .white.withAlphaComponent(0.96))
    static let foreground = dynamic(.black.withAlphaComponent(0.7), .white.withAlphaComponent(0.72))
    static let muted = dynamic(.black.withAlphaComponent(0.56), .white.withAlphaComponent(0.5))
    static let borderStrong = dynamic(.black.withAlphaComponent(0.14), .white.withAlphaComponent(0.14))
    static let primary = dynamic(.black.withAlphaComponent(0.9), .white.withAlphaComponent(0.94))
    static let onPrimary = dynamic(.white, .black)

    private static func dynamic(_ light: UIColor, _ dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension WidgetSnapshot {
    /// 위젯 고르기 화면의 예시
    static var sample: WidgetSnapshot {
        WidgetSnapshot(
            title: String(localized: "다가오는 정비"),
            emptyText: "",
            items: [
                .init(vehicleId: "", typeName: String(localized: "엔진오일"), vehicleName: "Avante",
                      next: "45,000km", tag: String(localized: "곧"), overdue: false),
                .init(vehicleId: "", typeName: String(localized: "에어 필터"), vehicleName: "Avante",
                      next: "2027. 3. 1.", tag: nil, overdue: false),
            ]
        )
    }
}
