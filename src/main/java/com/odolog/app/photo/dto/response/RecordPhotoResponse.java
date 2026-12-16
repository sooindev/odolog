package com.odolog.app.photo.dto.response;

/** 사진 한 장의 공개 id 와 붙은 기록의 공개 id. 내용은 따로 받음 */
public record RecordPhotoResponse(String id, String recordId) {
}
