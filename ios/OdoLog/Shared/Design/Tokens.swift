import SwiftUI
import UIKit

/// 색 토큰. 웹 index.css 의 :root(라이트)·:root.dark(다크) 와 같은 값(docs/DESIGN.md 0~4)
/// 화면에는 색 값을 적지 않고 역할만 씀
enum Odo {
    // 바닥. 순색이 아님(카드와 구분)
    static let background = dynamic(UIColor(rgb: 0xF4F4F6), UIColor(rgb: 0x17171A))

    // 글자 4단계. 앞의 셋은 AA 이상, faint 는 placeholder·장식만
    static let strong = dynamic(.black.withAlphaComponent(0.88), .white.withAlphaComponent(0.96))
    static let foreground = dynamic(.black.withAlphaComponent(0.7), .white.withAlphaComponent(0.72))
    static let muted = dynamic(.black.withAlphaComponent(0.56), .white.withAlphaComponent(0.5))
    static let faint = dynamic(.black.withAlphaComponent(0.4), .white.withAlphaComponent(0.35))

    // 면 5종
    static let card = dynamic(.white.withAlphaComponent(0.72), .white.withAlphaComponent(0.05))
    static let cardPressed = dynamic(.white.withAlphaComponent(0.96), .white.withAlphaComponent(0.075))
    static let fill = dynamic(.white.withAlphaComponent(0.86), .white.withAlphaComponent(0.06))
    static let wash = dynamic(.black.withAlphaComponent(0.045), .white.withAlphaComponent(0.07))
    static let sunken = dynamic(.black.withAlphaComponent(0.025), .white.withAlphaComponent(0.03))

    // 선 2단계. 그림자는 쓰지 않음
    static let border = dynamic(.black.withAlphaComponent(0.08), .white.withAlphaComponent(0.08))
    static let borderStrong = dynamic(.black.withAlphaComponent(0.14), .white.withAlphaComponent(0.14))
    static let input = dynamic(.black.withAlphaComponent(0.1), .white.withAlphaComponent(0.1))

    // 강조는 흰색(다크)·검정(라이트) 하나. 빨강은 "실패" 전용
    static let primary = dynamic(.black.withAlphaComponent(0.9), .white.withAlphaComponent(0.94))
    static let onPrimary = dynamic(.white, .black)
    static let secondary = dynamic(.black.withAlphaComponent(0.06), .white.withAlphaComponent(0.06))
    static let destructive = dynamic(UIColor(rgb: 0xC7362F), UIColor(rgb: 0xFF6F63))

    // 유리 위 테두리의 1px 빛. 카드도 같은 빛을 받음
    static let glassHighlight = dynamic(.white.withAlphaComponent(0.9), .white.withAlphaComponent(0.12))

    /// 색 판정은 SwiftUI 그리기 스레드에서도 불림. 메인 전용(기본 격리)이면 그 자리에서 앱이 멈춤
    nonisolated private static func dynamic(_ light: UIColor, _ dark: UIColor) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension UIColor {
    nonisolated convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// 모서리 반경. 바깥일수록 큼(DESIGN 16). 눌리는 것·배지는 Capsule
enum Radius {
    /// 카드. 폰 폭은 웹의 xl
    static let card: CGFloat = 16
    /// 카드 안 상자·통계 격자
    static let inner: CGFloat = 16
    /// 입력칸·안내 상자
    static let field: CGFloat = 12
    /// 차트 막대의 위 끝
    static let bar: CGFloat = 4
}

/// 곡선 하나(ease-apple)와 누른 버튼의 복귀(ease-spring). 위계는 시간으로(DESIGN 9)
enum Motion {
    static func apple(_ duration: Double) -> Animation {
        .timingCurve(0.16, 1, 0.3, 1, duration: duration)
    }

    static let spring = Animation.timingCurve(0.34, 1.56, 0.64, 1, duration: 0.45)
    static let press = Animation.timingCurve(0.16, 1, 0.3, 1, duration: 0.12)
    static let reveal = apple(0.36)
    static let draw = apple(0.7)

    /// 숫자 굴러가기. 변화 폭에 비례(0.45~1.4s)
    static func roll(from old: Double, to new: Double) -> Animation {
        let change = abs(new - old)
        let duration = min(1.4, max(0.45, 0.45 + log10(max(change, 1)) * 0.2))
        return .timingCurve(0.16, 1, 0.3, 1, duration: duration)
    }
}

/// 타입 스케일(DESIGN 6). Dynamic Type 을 따르도록 iOS 글자 크기 단계에 얹음
/// 웹 px 과 iOS 기본 크기가 같은 단계를 고름: body 15 = subheadline, caption 13 = footnote …
enum TypeStyle {
    case eyebrow, title, figure, section, lede, body, caption, unit, axis

    var font: Font {
        switch self {
        case .eyebrow: return .caption2.weight(.medium)
        case .title: return .largeTitle.weight(.semibold)
        case .figure: return .title2
        case .section: return .headline
        case .lede: return .callout
        case .body: return .subheadline
        case .caption: return .footnote
        case .unit: return .caption2
        case .axis: return .system(size: 10)
        }
    }

    /// 자간(pt). 웹 em 값 × 기본 크기. 한국어 눈썹은 0.06em(벌리면 "계 정")
    var tracking: CGFloat {
        switch self {
        case .eyebrow: return 0.66
        case .title: return -1.36
        case .figure: return -0.66
        case .section: return -0.37
        case .lede: return -0.18
        case .body: return -0.15
        default: return 0
        }
    }
}

extension View {
    func type(_ style: TypeStyle) -> some View {
        font(style.font).tracking(style.tracking)
    }
}

/// 차체 색(서버 VehicleColor). 유리 뒤의 빛으로만 씀 — 글자·버튼·상태에는 쓰지 않음(DESIGN 3 의 예외)
/// 다크에서 검정·라이트에서 흰색은 바닥과 같아져 빛이 사라지므로 한 단계 옮긴 값
enum CarPaint {
    static let all = ["WHITE", "SILVER", "GRAY", "BLACK", "RED", "BLUE", "GREEN", "YELLOW", "ORANGE", "BROWN"]

    /// 모르는 값·null 은 빛 없음. 세기(알파)까지 담음 — 색마다 다름
    /// 가장 위 글자 자리(최대의 80%)에서 muted 가 AA(4.5)를 넘는 최대치. 웹 index.css 의 --paint-* 와 같은 값
    static func glow(_ name: String?) -> Color? {
        switch name {
        case "WHITE": return dynamic(0xC9D3DE, 0.34, 0xFFFFFF, 0.14)
        case "SILVER": return dynamic(0xA9B2BD, 0.34, 0xC4CBD4, 0.17)
        case "GRAY": return dynamic(0x7A828C, 0.27, 0x8C939C, 0.26)
        case "BLACK": return dynamic(0x2B2F36, 0.16, 0x4A5260, 0.42)
        case "RED": return dynamic(0xE0353C, 0.21, 0xE5484D, 0.31)
        case "BLUE": return dynamic(0x2F6BDE, 0.22, 0x3D7BF0, 0.30)
        case "GREEN": return dynamic(0x2E9E62, 0.29, 0x34B06D, 0.24)
        case "YELLOW": return dynamic(0xF0B915, 0.34, 0xF2C230, 0.17)
        case "ORANGE": return dynamic(0xF0782A, 0.32, 0xF5873A, 0.22)
        case "BROWN": return dynamic(0x8F5B38, 0.22, 0xA46B45, 0.33)
        default: return nil
        }
    }

    /// 고르는 칸의 견본. 실제 차 색(빛 값과 달리 테마로 옮기지 않고 불투명)
    static func swatch(_ name: String) -> Color {
        switch name {
        case "WHITE": return Color(UIColor(rgb: 0xF7F7F5))
        case "SILVER": return Color(UIColor(rgb: 0xC0C5CC))
        case "GRAY": return Color(UIColor(rgb: 0x6E747C))
        case "BLACK": return Color(UIColor(rgb: 0x18191C))
        case "RED": return Color(UIColor(rgb: 0xE0353C))
        case "BLUE": return Color(UIColor(rgb: 0x2F6BDE))
        case "GREEN": return Color(UIColor(rgb: 0x2E9E62))
        case "YELLOW": return Color(UIColor(rgb: 0xF0B915))
        case "ORANGE": return Color(UIColor(rgb: 0xF0782A))
        case "BROWN": return Color(UIColor(rgb: 0x8F5B38))
        default: return .clear
        }
    }

    static func label(_ name: String) -> String {
        switch name {
        case "WHITE": return String(localized: "흰색", bundle: .app)
        case "SILVER": return String(localized: "은색", bundle: .app)
        case "GRAY": return String(localized: "회색", bundle: .app)
        case "BLACK": return String(localized: "검정", bundle: .app)
        case "RED": return String(localized: "빨강", bundle: .app)
        case "BLUE": return String(localized: "파랑", bundle: .app)
        case "GREEN": return String(localized: "초록", bundle: .app)
        case "YELLOW": return String(localized: "노랑", bundle: .app)
        case "ORANGE": return String(localized: "주황", bundle: .app)
        case "BROWN": return String(localized: "갈색", bundle: .app)
        default: return name
        }
    }

    nonisolated private static func dynamic(_ light: UInt32, _ lightAlpha: CGFloat, _ dark: UInt32, _ darkAlpha: CGFloat) -> Color {
        let l = UIColor(rgb: light).withAlphaComponent(lightAlpha), d = UIColor(rgb: dark).withAlphaComponent(darkAlpha)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? d : l })
    }
}

/// 화면 위쪽에 번지는 차 색 빛. 스크롤하면 내용과 함께 올라가 헤더 유리 밑을 지나감
/// 여러 대면 셋까지 나란히 번짐(홈)
struct PaintGlow: View {
    let colors: [Color]

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let shown = Array(colors.prefix(3))
        // 세기는 색 토큰에 담김. 투명도 줄이기면 35% — 유리가 불투명해져 굴절될 것이 없음
        // 겹치는 빛은 더해지므로 여럿이면 하나씩 70%
        let strength = (reduceTransparency ? 0.35 : 1) * (shown.count > 1 ? 0.7 : 1)
        ZStack {
            ForEach(Array(shown.enumerated()), id: \.offset) { index, color in
                EllipticalGradient(
                    colors: [color.opacity(strength), color.opacity(strength * 0.35), color.opacity(0)],
                    center: Self.center(index, of: shown.count),
                    startRadiusFraction: 0,
                    endRadiusFraction: shown.count > 1 ? 0.6 : 0.75
                )
            }
        }
        .frame(height: 560)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func center(_ index: Int, of count: Int) -> UnitPoint {
        switch count {
        case 2: return UnitPoint(x: index == 0 ? 0.2 : 0.8, y: 0)
        case 3: return UnitPoint(x: [0.12, 0.5, 0.88][index], y: 0)
        default: return .top
        }
    }
}
