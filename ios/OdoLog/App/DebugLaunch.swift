import SwiftUI

/// 개발용 자동 로그인. 시뮬레이터 화면 확인을 손 없이 하려고. Release 빌드에는 없음
enum DebugLaunch {
    static func apply(_ auth: AuthStore, _ router: AppRouter) async {
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        // 다른 계정으로 남아 있으면 로그아웃 뒤 로그인. 공유처럼 두 계정을 오가는 확인용
        if let email = env["ODOLOG_DEBUG_EMAIL"], let password = env["ODOLOG_DEBUG_PASSWORD"], auth.user?.email != email {
            if auth.user != nil { await auth.logout() }
            try? await auth.login(email: email, password: password)
        }
        // 처음 열 화면: 차량 공개 id 또는 profile
        switch env["ODOLOG_DEBUG_SCREEN"] {
        case nil, "", "home": break
        case "profile": router.tab = .profile
        case "vehicles": router.tab = .vehicles
        case let id?: router.openVehicle(id)
        }
        // 빠른 동작 흉내(odolog://vehicles/{id}?new=fuel). 아이콘 메뉴는 명령줄로 누를 수 없어서
        if let text = env["ODOLOG_DEBUG_URL"], let url = URL(string: text) {
            QuickActions.shared.pendingURL = url
        }
        #endif
    }

    /// 화면을 가운데·맨 아래·비율 위치부터 열기(긴 화면의 아래쪽 확인용)
    static var startAnchor: UnitPoint {
        #if DEBUG
        switch ProcessInfo.processInfo.environment["ODOLOG_DEBUG_SCROLL"] {
        case "bottom": return .bottom
        case "center": return .center
        // 0~1 사이 숫자면 그 높이부터(예: 0.25)
        case let value?: return Double(value).map { UnitPoint(x: 0.5, y: $0) } ?? .top
        default: return .top
        }
        #else
        return .top
        #endif
    }
}

import WidgetKit

extension DebugLaunch {
    /// 로그인 뒤 탭 대신 위젯 미리보기(ODOLOG_DEBUG_SCREEN=widget). Release 는 늘 false
    static var showsWidgetPreview: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["ODOLOG_DEBUG_SCREEN"] == "widget"
        #else
        false
        #endif
    }

    @ViewBuilder static var widgetPreview: some View {
        #if DEBUG
        WidgetPreview()
        #endif
    }
}

#if DEBUG
/// 위젯 세 크기와 빈 상태. 홈 화면에 올리지 않고 모양을 보려고
private struct WidgetPreview: View {
    @State private var snapshot: WidgetSnapshot?

    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 20) {
                tile(.systemSmall, snapshot, width: 170, height: 170)
                tile(.accessoryRectangular, snapshot, width: 160, height: 72)
            }
            tile(.systemMedium, snapshot, width: 364, height: 170)
            HStack(spacing: 20) {
                tile(.systemSmall, nil, width: 170, height: 170)
                Spacer()
            }
            .frame(width: 364)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [.indigo.opacity(0.5), .teal.opacity(0.4)], startPoint: .top, endPoint: .bottom))
        .task { snapshot = WidgetSnapshot.load() }
    }

    private func tile(_ family: WidgetFamily, _ shown: WidgetSnapshot?, width: CGFloat, height: CGFloat) -> some View {
        let lock = family == .accessoryRectangular
        return UpcomingServiceView(snapshot: shown, family: family)
            .padding(lock ? 8 : 16)
            .frame(width: width, height: height)
            .background(lock ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(WidgetColor.background),
                        in: RoundedRectangle(cornerRadius: lock ? 14 : 22, style: .continuous))
    }
}
#endif
