import Foundation

/// 서버 주소. 시뮬레이터의 localhost 는 이 맥
enum APIConfig {
    #if DEBUG
    static let baseURL = URL(string: "http://localhost:8080")!
    #else
    // 배포 주소가 정해지면 교체
    static let baseURL = URL(string: "https://odolog.invalid")!
    #endif
}

/// 서버 요청 래퍼. 웹의 shared/api/client.ts 대응
/// 세션은 JSESSIONID 쿠키, CSRF 는 XSRF-TOKEN 쿠키 값을 헤더로 되돌림(double submit)
final class APIClient {
    static let shared = APIClient()

    private static let csrfCookie = "XSRF-TOKEN"
    private static let csrfHeader = "X-XSRF-TOKEN"

    private let session: URLSession
    private let cookies: HTTPCookieStorage
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(cookies: HTTPCookieStorage = .shared) {
        let config = URLSessionConfiguration.default
        config.httpCookieStorage = cookies
        config.httpCookieAcceptPolicy = .always
        config.httpShouldSetCookies = true
        self.cookies = cookies
        self.session = URLSession(configuration: config)
    }

    func get<T: Decodable>(_ path: String) async throws(APIError) -> T {
        try decode(await send("GET", path, body: nil))
    }

    func post<T: Decodable>(_ path: String, body: (any Encodable)? = nil) async throws(APIError) -> T {
        try decode(await send("POST", path, body: body))
    }

    /// 204 응답용
    func postNoContent(_ path: String, body: (any Encodable)? = nil) async throws(APIError) {
        _ = try await send("POST", path, body: body)
    }

    private func send(_ method: String, _ path: String, body: (any Encodable)?) async throws(APIError) -> Data {
        do {
            return try await sendOnce(method, path, body: body)
        } catch .server(403, let error) where error?.code == "CSRF_REJECTED" && method != "GET" {
            // 첫 쓰기 요청엔 토큰 쿠키가 없음. 거절 응답이 쿠키를 발급하므로 한 번만 재시도
            do {
                return try await sendOnce(method, path, body: body)
            } catch .server(403, let retried) where retried?.code == "CSRF_REJECTED" {
                #if DEBUG
                // http 개발 서버가 Secure 쿠키를 주면 URLSession 이 쿠키를 안 실어 보냄
                print("CSRF_REJECTED 반복. 백엔드에 SPRING_PROFILES_ACTIVE=dev 가 빠졌는지 확인(쿠키 secure)")
                #endif
                throw .server(status: 403, body: retried)
            }
        }
    }

    private func sendOnce(_ method: String, _ path: String, body: (any Encodable)?) async throws(APIError) -> Data {
        var request = URLRequest(url: APIConfig.baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? encoder.encode(body)
        }

        if let token = csrfToken() {
            request.setValue(token, forHTTPHeaderField: Self.csrfHeader)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw .network
        }

        guard let http = response as? HTTPURLResponse else {
            throw .network
        }

        guard (200..<300).contains(http.statusCode) else {
            throw .server(status: http.statusCode, body: try? decoder.decode(ErrorResponse.self, from: data))
        }

        return data
    }

    private func decode<T: Decodable>(_ data: Data) throws(APIError) -> T {
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            // 서버와 앱의 모양이 어긋남. 서버 오류와 같게 취급
            throw .server(status: 500, body: nil)
        }
    }

    private func csrfToken() -> String? {
        cookies.cookies(for: APIConfig.baseURL)?
            .first { $0.name == Self.csrfCookie }?
            .value
    }
}
