package com.odolog.app.share.dto.response;

/** 수락 화면의 안내. 어느 차를 누가 공유하는지 */
public record InvitationPreviewResponse(
        String manufacturer,
        String modelName,
        String plateNumber,
        String ownerNickname,
        /** 내 차의 초대 링크를 연 경우. 수락하면 400 */
        boolean mine,
        /** 이미 함께 쓰는 차. 수락해도 바뀌는 것 없음 */
        boolean alreadyMember
) {
}
