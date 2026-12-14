import Foundation
import Observation

/// 로그인 상태. 웹의 AuthContext 대응
@Observable
final class AuthStore {
    enum State: Equatable {
        case checking
        case unreachable
        case loggedOut
        case loggedIn(UserResponse)
    }

    /// 로그인 화면 위의 안내
    enum Notice: Equatable {
        case sessionEnded
        case passwordReset
        case withdrawn
    }

    private(set) var state: State = .checking
    var notice: Notice?

    var user: UserResponse? {
        if case let .loggedIn(user) = state { return user }
        return nil
    }

    init(client: APIClient = .shared) {
        // 다른 곳에서 세션이 끊기면 로그인 화면으로
        client.onUnauthorized = { [weak self] in
            guard let self, self.user != nil else { return }
            self.endLocally(notice: .sessionEnded)
        }
    }

    /// 앱 기동 시 세션 복구. 쿠키가 남아 있으면 로그인 상태로
    func restore() async {
        state = .checking
        do {
            state = .loggedIn(try await AuthAPI.fetchMe())
        } catch .network {
            state = .unreachable
        } catch {
            state = .loggedOut
        }
    }

    func login(email: String, password: String) async throws(APIError) {
        let user = try await AuthAPI.login(LoginRequest(email: email, password: password))
        notice = nil
        state = .loggedIn(user)
    }

    /// 가입 완료. 서버가 세션까지 만듦
    func signUp(_ request: SignUpRequest) async throws(APIError) {
        let user = try await AuthAPI.signUp(request)
        notice = nil
        state = .loggedIn(user)
    }

    /// 설정·닉네임 변경 결과 반영
    func update(_ user: UserResponse) {
        state = .loggedIn(user)
    }

    /// 서버 실패와 무관하게 화면은 로그아웃
    func logout() async {
        try? await AuthAPI.logout()
        endLocally(notice: nil)
    }

    /// 탈퇴·재설정처럼 서버가 이미 세션을 끊은 경우
    func endLocally(notice: Notice?) {
        APIClient.shared.clearSessionCookie()
        ServiceReminders.clear()
        WidgetSync.clear()
        QuickActions.clear()
        self.notice = notice
        state = .loggedOut
    }
}
