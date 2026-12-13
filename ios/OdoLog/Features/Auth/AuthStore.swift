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

    private(set) var state: State = .checking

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
        state = .loggedIn(user)
    }

    /// 서버 실패와 무관하게 화면은 로그아웃. 남은 세션 쿠키도 버림
    func logout() async {
        try? await AuthAPI.logout()
        HTTPCookieStorage.shared.cookies(for: APIConfig.baseURL)?
            .filter { $0.name == "JSESSIONID" }
            .forEach(HTTPCookieStorage.shared.deleteCookie)
        state = .loggedOut
    }
}
