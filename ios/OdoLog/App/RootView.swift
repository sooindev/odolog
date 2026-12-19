import SwiftUI

/// 로그인 상태에 따라 화면 갈림. 웹의 HomePage·ProtectedRoute 대응
struct RootView: View {
    @Environment(AuthStore.self) private var auth

    /// 메일 링크로 열린 토큰 화면
    enum LinkSheet: Identifiable {
        case signUp(String)
        case resetPassword(String)
        case emailChange(String)
        case shareInvitation(String)

        var id: String {
            switch self {
            case let .signUp(token): return "s" + token
            case let .resetPassword(token): return "r" + token
            case let .emailChange(token): return "e" + token
            case let .shareInvitation(token): return "v" + token
            }
        }
    }

    @State private var linkSheet: LinkSheet?
    @State private var router = AppRouter()
    @State private var quickActions = QuickActions.shared
    @State private var connectivity = Connectivity.shared
    @AppStorage(ThemeChoice.storageKey) private var theme = ThemeChoice.system.rawValue
    @AppStorage(AppLocalization.storageKey) private var savedLanguage = ""
    @Environment(\.scenePhase) private var scenePhase

    /// 계정 언어 > 로그인 전에 고른 언어 > 기기 언어
    private var language: AppLanguage {
        if let user = auth.user { return AppLanguage(rawValue: user.language) ?? .ko }
        return AppLanguage(rawValue: savedLanguage) ?? .device
    }

    var body: some View {
        // 그리기 전에 문구 묶음부터 바꿈. 아래 id 가 화면을 새로 그림
        let _ = AppLocalization.apply(language)
        Group {
            switch auth.state {
            case .checking:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .unreachable:
                EmptyState(symbol: "wifi.exclamationmark", title: String(localized: "서버에 연결하지 못했습니다", bundle: .app)) {
                    Button("다시 시도") {
                        Task { await auth.restore() }
                    }
                    .buttonStyle(.glass(.small))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loggedOut:
                LoginView()
            case let .loggedIn(user):
                if DebugLaunch.showsWidgetPreview {
                    DebugLaunch.widgetPreview
                } else {
                    MainTabView()
                        .environment(\.formatter, Formatter(user: user))
                        .environment(router)
                        // 계정이 바뀌면 탭 안의 화면 상태를 통째로 버림
                        .id(user.email)
                }
            }
        }
        .id(language)
        .environment(\.locale, Locale(identifier: language.localeIdentifier))
        .preferredColorScheme(ThemeChoice(rawValue: theme)?.scheme)
        // 로그인하면 계정 언어를 기억. 로그아웃해도 언어가 안 바뀌게
        .onChange(of: auth.user?.language) { _, new in
            if let new { savedLanguage = new }
        }
        .background(Odo.background)
        // 강조색은 흰색(다크)·검정(라이트) 하나. 시스템 파랑을 쓰지 않음
        .tint(Odo.primary)
        .task {
            await auth.restore()
            await DebugLaunch.apply(auth, router)
        }
        // 로그인·설정(언어·시간대·단위) 변경 때 알림·위젯 다시 만듦. 로그아웃은 AuthStore 가 지움
        .task(id: auth.user) {
            if let user = auth.user {
                // 기기에 남은 새 기록부터. 알림·위젯이 보낸 뒤의 값을 읽게
                await Outbox.shared.flush(for: user)
                await ServiceReminders.refresh(for: user)
                await WidgetSync.refresh(for: user)
            }
        }
        // 앱에서 고친 기록을 알림에 반영. 다른 기기에서 고친 것도 열 때마다
        .onChange(of: scenePhase) { _, phase in
            guard let user = auth.user, phase != .inactive else { return }
            refreshReminders(for: user, inBackground: phase == .background)
        }
        // 다시 연결되면 세션 확인 → 남은 새 기록 보내기
        .onChange(of: connectivity.isOnline) { _, online in
            guard online else { return }
            Task {
                await auth.confirmIfProvisional()
                if let user = auth.user { await Outbox.shared.flush(for: user) }
            }
        }
        .onOpenURL(perform: open)
        // 아이콘 빠른 동작. 꺼져 있다 켜진 경우는 첫 화면 전에 이미 값이 있음
        .onChange(of: quickActions.pendingURL, initial: true) { _, url in
            guard let url else { return }
            quickActions.pendingURL = nil
            open(url)
        }
        .sheet(item: $linkSheet) { sheet in
            Group {
                switch sheet {
                case let .signUp(token): SignUpCompleteView(token: token)
                case let .resetPassword(token): ResetPasswordView(token: token)
                case let .emailChange(token): EmailChangeConfirmView(token: token)
                case let .shareInvitation(token): AcceptInvitationView(token: token)
                }
            }
            // 시트는 탭 화면 밖이라 탭에 준 라우터가 닿지 않음. 수락 뒤 그 차를 여는 데 필요
            .environment(router)
            // 시트는 위의 tint·locale 밖이라 다시 줌. 없으면 버튼이 시스템 파랑, 날짜가 기기 언어
            .environment(\.locale, Locale(identifier: language.localeIdentifier))
            .tint(Odo.primary)
        }
    }

    /// 백그라운드로 갈 때는 조회가 끝날 때까지 몇 초 더 깨어 있게
    private func refreshReminders(for user: UserResponse, inBackground: Bool) {
        let taskId = inBackground ? UIApplication.shared.beginBackgroundTask() : .invalid
        Task {
            await auth.confirmIfProvisional()
            await Outbox.shared.flush(for: user)
            await ServiceReminders.refresh(for: user)
            await WidgetSync.refresh(for: user)
            if taskId != .invalid { UIApplication.shared.endBackgroundTask(taskId) }
        }
    }

    /// 웹 링크(https://…/signup/complete?token=)와 odolog://signup/complete?token= 둘 다. 주소 변경은 odolog://email-change/confirm?token=, 공유 초대는 odolog://vehicle-invitations/accept?token=
    private func open(_ url: URL) {
        let path = url.scheme == "odolog" ? "/" + (url.host() ?? "") + url.path() : url.path()

        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []

        // 차량 하나 열기(odolog://vehicles/{공개 id}). new=fuel·maintenance·services·expense 면 새 기록 폼까지
        let parts = path.split(separator: "/")
        // 차량 탭(odolog://vehicles). 단축어가 0대일 때 등록으로 보냄
        if parts == ["vehicles"] {
            router.tab = .vehicles
            router.vehiclePath = NavigationPath()
            return
        }
        if parts.count == 2, parts[0] == "vehicles" {
            let newRecord = query.first(where: { $0.name == "new" })?.value.flatMap(AppRouter.NewRecord.init(rawValue:))
            router.openVehicle(String(parts[1]), newRecord: newRecord)
            return
        }

        guard let token = query.first(where: { $0.name == "token" })?.value,
            !token.isEmpty
        else { return }

        switch path {
        case "/signup/complete": linkSheet = .signUp(token)
        case "/reset-password": linkSheet = .resetPassword(token)
        case "/email-change/confirm": linkSheet = .emailChange(token)
        case "/vehicle-invitations/accept": linkSheet = .shareInvitation(token)
        default: break
        }
    }
}

struct MainTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        return TabView(selection: $router.tab) {
            // 홈은 계기판. 앱 아이콘·로그인 화면의 GaugeMark 와 같은 모양
            Tab("홈", systemImage: "gauge.with.dots.needle.67percent", value: .home) {
                DashboardView()
            }
            Tab("차량", systemImage: "car", value: .vehicles) {
                VehicleListView()
            }
            Tab("내 정보", systemImage: "person.crop.circle", value: AppRouter.TabKey.profile) {
                ProfileView()
            }
        }
        // 내려 읽는 동안 탭 바를 지금 탭 하나로 접음. 긴 화면 아래쪽 숫자를 가리지 않게
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory { RecordAccessory() }
    }
}
