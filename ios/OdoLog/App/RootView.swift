import SwiftUI

/// 로그인 상태에 따라 화면 갈림. 웹의 HomePage·ProtectedRoute 대응
struct RootView: View {
    @Environment(AuthStore.self) private var auth

    var body: some View {
        Group {
            switch auth.state {
            case .checking:
                ProgressView()
            case .unreachable:
                ContentUnavailableView {
                    Label("서버에 연결하지 못했습니다", systemImage: "wifi.exclamationmark")
                } actions: {
                    Button("다시 시도") {
                        Task { await auth.restore() }
                    }
                }
            case .loggedOut:
                LoginView()
            case let .loggedIn(user):
                HomeView(user: user)
            }
        }
        .task { await auth.restore() }
    }
}
