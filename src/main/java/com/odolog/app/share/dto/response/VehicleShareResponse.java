package com.odolog.app.share.dto.response;

import java.time.LocalDateTime;
import java.util.List;

/** 주인이 보는 공유 상태. 함께 쓰는 사람과 아직 수락하지 않은 초대 */
public record VehicleShareResponse(
        List<Member> members,
        List<Invitation> invitations,
        /** 함께 쓰는 사람 + 보낸 초대의 상한 */
        int limit
) {

    public record Member(
            /** 공개 id. 내보내기 주소용 */
            String id,
            String nickname,
            String email
    ) {
    }

    public record Invitation(
            String id,
            String email,
            LocalDateTime expiresAt
    ) {
    }
}
