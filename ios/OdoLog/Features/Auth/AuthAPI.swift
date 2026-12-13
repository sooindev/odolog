import Foundation

/// 백엔드 user DTO 대응. 백엔드 변경 시 함께 수정
struct UserResponse: Decodable, Equatable {
    let email: String
    let nickname: String
    // 문자열 그대로. 서버에 새 값이 생겨도 옛 앱이 해독에 실패하지 않게
    let language: String
    let timeZone: String
    let currency: String
    let unitSystem: String
}

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

/// 회원 관련 엔드포인트
enum AuthAPI {
    /// 세션 복구용. 401 이 정상 응답
    static func fetchMe() async throws(APIError) -> UserResponse {
        try await APIClient.shared.get("/api/users/me")
    }

    static func login(_ request: LoginRequest) async throws(APIError) -> UserResponse {
        try await APIClient.shared.post("/api/users/login", body: request)
    }

    static func logout() async throws(APIError) {
        try await APIClient.shared.postNoContent("/api/users/logout")
    }
}
