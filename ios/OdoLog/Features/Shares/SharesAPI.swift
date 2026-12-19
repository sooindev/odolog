import Foundation

/// 주인이 보는 공유 상태. 함께 쓰는 사람과 아직 수락하지 않은 초대
nonisolated struct VehicleShareResponse: Decodable {
    let members: [Member]
    let invitations: [Invitation]
    /// 함께 쓰는 사람 + 보낸 초대의 상한
    let limit: Int

    nonisolated struct Member: Decodable, Identifiable {
        let id: String
        let nickname: String
        let email: String
    }

    nonisolated struct Invitation: Decodable, Identifiable {
        let id: String
        let email: String
        /// 'yyyy-MM-ddTHH:mm:ss' 서버 시각. 날짜만 씀
        let expiresAt: String
    }
}

/// 수락 화면의 안내
nonisolated struct InvitationPreview: Decodable {
    let manufacturer: String
    let modelName: String
    let plateNumber: String
    let ownerNickname: String
    /// 내 차의 링크를 연 경우
    let mine: Bool
    /// 이미 함께 쓰는 차
    let alreadyMember: Bool
}

nonisolated struct ShareInviteRequest: Encodable {
    let email: String
}

nonisolated struct ShareTokenRequest: Encodable {
    let token: String
}

/// 차량 공유. 관리는 주인만, 수락·그만두기는 받은 사람
enum SharesAPI {
    private static func base(_ vehicleId: String) -> String { "/api/vehicles/\(vehicleId)/shares" }

    static func get(_ vehicleId: String) async throws(APIError) -> VehicleShareResponse {
        try await APIClient.shared.get(base(vehicleId))
    }

    /// 가입된 주소든 아니든 204
    static func invite(_ vehicleId: String, email: String) async throws(APIError) {
        try await APIClient.shared.send("POST", base(vehicleId) + "/invitations", json: ShareInviteRequest(email: email))
    }

    static func cancelInvitation(_ vehicleId: String, _ invitationId: String) async throws(APIError) {
        try await APIClient.shared.send("DELETE", base(vehicleId) + "/invitations/\(invitationId)")
    }

    static func removeMember(_ vehicleId: String, _ memberId: String) async throws(APIError) {
        try await APIClient.shared.send("DELETE", base(vehicleId) + "/members/\(memberId)")
    }

    static func leave(_ vehicleId: String) async throws(APIError) {
        try await APIClient.shared.send("DELETE", base(vehicleId) + "/me")
    }

    /// 토큰은 URL 이 아니라 본문으로(주소는 로그에 남음)
    static func preview(token: String) async throws(APIError) -> InvitationPreview {
        try await APIClient.shared.post("/api/vehicle-invitations/preview", body: ShareTokenRequest(token: token))
    }

    static func accept(token: String) async throws(APIError) -> VehicleResponse {
        try await APIClient.shared.post("/api/vehicle-invitations/accept", body: ShareTokenRequest(token: token))
    }
}
