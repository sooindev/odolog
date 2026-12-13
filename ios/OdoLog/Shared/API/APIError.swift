import Foundation

/// 서버 오류 본문. 백엔드 ErrorResponse 대응
struct ErrorResponse: Decodable {
    let code: String?
    let message: String?
    let field: String?
    let retryAfterMinutes: Int?
}

/// 요청 실패. 서버에 닿지 못한 경우와 서버가 거절한 경우 구분
enum APIError: Error {
    case network
    case server(status: Int, body: ErrorResponse?)

    var status: Int? {
        if case let .server(status, _) = self { return status }
        return nil
    }

    var code: String? {
        if case let .server(_, body) = self { return body?.code }
        return nil
    }

    /// 화면 문구. 서버 message 는 한국어 원문이라 쓰지 않고 code 로 고름
    var displayMessage: String {
        switch self {
        case .network:
            return String(localized: "서버에 연결하지 못했습니다. 인터넷 연결을 확인하고 다시 시도해 주세요.")
        case let .server(status, body):
            switch body?.code {
            case "LOGIN_FAILED":
                return String(localized: "이메일 또는 비밀번호가 올바르지 않습니다.")
            case "VALIDATION_FAILED":
                return String(localized: "입력한 값을 다시 확인해 주세요.")
            case "TOO_MANY_LOGIN_ATTEMPTS":
                let minutes = body?.retryAfterMinutes ?? 10
                return String(localized: "로그인 시도가 너무 많습니다. \(minutes)분 후 다시 시도해 주세요.")
            case "CSRF_REJECTED":
                return String(localized: "요청을 확인할 수 없습니다. 앱을 다시 열고 시도해 주세요.")
            case "LOGIN_REQUIRED":
                return String(localized: "로그인이 필요합니다.")
            default:
                return status >= 500
                    ? String(localized: "서버에서 요청을 처리하지 못했습니다. 잠시 후 다시 시도해 주세요.")
                    : String(localized: "요청에 실패했습니다 (HTTP \(status))")
            }
        }
    }
}
