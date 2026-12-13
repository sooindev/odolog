import Foundation

/// 개발용 자동 로그인. 시뮬레이터 화면 확인을 손 없이 하려고. Release 빌드에는 없음
enum DebugLaunch {
    static func apply(_ auth: AuthStore, _ router: AppRouter) async {
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        if auth.user == nil, let email = env["ODOLOG_DEBUG_EMAIL"], let password = env["ODOLOG_DEBUG_PASSWORD"] {
            try? await auth.login(email: email, password: password)
        }
        // 처음 열 화면: 차량 공개 id 또는 profile
        switch env["ODOLOG_DEBUG_SCREEN"] {
        case nil: break
        case "profile": router.tab = .profile
        case "vehicles": router.tab = .vehicles
        case let id?: router.openVehicle(id)
        }
        #endif
    }
}
