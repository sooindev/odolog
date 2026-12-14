import SwiftUI
import WidgetKit

/// 위젯 그림. 앱의 개발용 미리보기(DebugLaunch)도 같이 쓰려고 공유 폴더에 둠
struct UpcomingServiceView: View {
    let snapshot: WidgetSnapshot?
    let family: WidgetFamily

    var body: some View {
        if let snapshot, let first = snapshot.items.first {
            switch family {
            case .systemMedium: medium(snapshot)
            case .accessoryRectangular: rectangular(first)
            default: small(first)
            }
        } else {
            empty
        }
    }

    // 작은 위젯: 가장 급한 것 하나. 위는 아이콘·이름표, 아래에 글자를 모아 카드 아래쪽에 무게
    private func small(_ item: WidgetSnapshot.Item) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                WidgetSymbolCircle(symbol: item.symbol)
                Spacer(minLength: 4)
                if let tag = item.tag { WidgetTag(text: tag, emphasized: item.overdue) }
            }
            Spacer(minLength: 8)
            Text(item.typeName)
                .font(.headline)
                .tracking(-0.37)
                .foregroundStyle(WidgetColor.strong)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(item.vehicleName)
                .font(.footnote)
                .foregroundStyle(WidgetColor.foreground)
                .lineLimit(1)
                .padding(.top, 2)
            Text(item.next)
                .font(.caption2)
                .foregroundStyle(WidgetColor.muted)
                .lineLimit(2)
                .monospacedDigit()
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(WidgetSnapshot.url(for: item.vehicleId))
    }

    // 중간 위젯: 카드 제목 + 괘선으로 나눈 줄 셋(웹 카드의 divide-y)
    private func medium(_ snapshot: WidgetSnapshot) -> some View {
        let items = Array(snapshot.items.prefix(3))
        return VStack(alignment: .leading, spacing: 0) {
            Text(snapshot.title)
                .font(.subheadline.weight(.semibold))
                .tracking(-0.15)
                .foregroundStyle(WidgetColor.strong)
                .padding(.bottom, 6)
            ForEach(Array(items.enumerated()), id: \.element) { index, item in
                if index > 0 { WidgetHairline() }
                Link(destination: WidgetSnapshot.url(for: item.vehicleId) ?? URL(string: "odolog://")!) {
                    row(item)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(_ item: WidgetSnapshot.Item) -> some View {
        HStack(spacing: 10) {
            WidgetSymbolCircle(symbol: item.symbol, size: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.typeName)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(WidgetColor.strong)
                Text(verbatim: "\(item.vehicleName) · \(item.next)")
                    .font(.caption2)
                    .foregroundStyle(WidgetColor.muted)
                    .monospacedDigit()
            }
            .lineLimit(1)
            Spacer(minLength: 4)
            if let tag = item.tag { WidgetTag(text: tag, emphasized: item.overdue) }
        }
        .padding(.vertical, 5)
    }

    // 잠금 화면. 시스템이 색을 정하므로 글자 굵기로만 위계
    private func rectangular(_ item: WidgetSnapshot.Item) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                if let symbol = item.symbol {
                    Image(systemName: symbol).font(.caption.weight(.semibold))
                }
                Text([item.tag, item.typeName].compactMap { $0 }.joined(separator: " · "))
                    .font(.headline)
            }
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
                WidgetSymbolCircle(symbol: "wrench.and.screwdriver")
                Spacer(minLength: 0)
                Text(snapshot?.title ?? String(localized: "다가오는 정비"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WidgetColor.strong)
            }
            // 앱을 한 번도 안 열었으면 앱이 쓴 안내가 없음
            Text(snapshot?.emptyText ?? String(localized: "오도로그에 로그인하면 다가오는 정비가 여기에 보입니다."))
                .font(.caption)
                .foregroundStyle(WidgetColor.muted)
                .lineLimit(4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// 정비 종류 아이콘. 앱 차량 상세의 묶음 이름과 같은 회색 원(sunken)
private struct WidgetSymbolCircle: View {
    let symbol: String?
    var size: CGFloat = 30

    var body: some View {
        Image(systemName: symbol ?? "wrench.and.screwdriver")
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(WidgetColor.muted)
            .frame(width: size, height: size)
            .background(WidgetColor.sunken, in: Circle())
            .accessibilityHidden(true)
    }
}

/// 1px 괘선(--border)
private struct WidgetHairline: View {
    @Environment(\.displayScale) private var scale

    var body: some View {
        Rectangle()
            .fill(WidgetColor.border)
            .frame(height: 1 / scale)
            .padding(.leading, 34)
    }
}

/// 지남은 채운 이름표, 곧은 옅은 테두리. 색이 아니라 대비로(앱 Tag 와 같은 규칙)
private struct WidgetTag: View {
    let text: String
    let emphasized: Bool

    var body: some View {
        Text(text)
            .font(.caption2.weight(emphasized ? .medium : .regular))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .foregroundStyle(emphasized ? WidgetColor.strong : WidgetColor.muted)
            .overlay(Capsule().strokeBorder(emphasized ? WidgetColor.strong.opacity(0.3) : WidgetColor.border))
    }
}

/// 앱 Odo 토큰 중 위젯이 쓰는 것만. 앱 Tokens.swift 를 바꾸면 같이
enum WidgetColor {
    // 카드 면(card)을 바닥 위에 얹은 불투명 값. 위젯 하나가 곧 카드 하나
    static let background = dynamic(UIColor(red: 0xFC / 255, green: 0xFC / 255, blue: 0xFD / 255, alpha: 1),
                                    UIColor(red: 0x23 / 255, green: 0x23 / 255, blue: 0x25 / 255, alpha: 1))
    static let strong = dynamic(.black.withAlphaComponent(0.88), .white.withAlphaComponent(0.96))
    static let foreground = dynamic(.black.withAlphaComponent(0.7), .white.withAlphaComponent(0.72))
    static let muted = dynamic(.black.withAlphaComponent(0.56), .white.withAlphaComponent(0.5))
    static let border = dynamic(.black.withAlphaComponent(0.08), .white.withAlphaComponent(0.08))
    static let sunken = dynamic(.black.withAlphaComponent(0.045), .white.withAlphaComponent(0.07))

    /// 색 판정은 그리기 스레드에서도 불림. 메인 전용(기본 격리)이면 멈춤
    nonisolated private static func dynamic(_ light: UIColor, _ dark: UIColor) -> Color {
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
                .init(vehicleId: "", typeName: String(localized: "엔진오일"), symbol: "drop", vehicleName: "Avante",
                      next: "45,000km", tag: String(localized: "곧"), overdue: false),
                .init(vehicleId: "", typeName: String(localized: "에어 필터"), symbol: "wind", vehicleName: "Avante",
                      next: "2027. 3. 1.", tag: nil, overdue: false),
            ]
        )
    }
}
