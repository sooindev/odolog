package com.odolog.app.share.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 초대 링크의 토큰. URL 이 아니라 본문으로(주소는 로그에 남음) */
public record ShareTokenRequest(

        // 발급 토큰은 43자. 넉넉히 두되 수 MB 를 해시하지 않게
        @NotBlank
        @Size(max = 100)
        String token
) {
}
