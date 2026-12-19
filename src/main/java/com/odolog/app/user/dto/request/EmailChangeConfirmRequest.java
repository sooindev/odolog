package com.odolog.app.user.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 링크의 토큰. 발급 토큰은 43자 */
public record EmailChangeConfirmRequest(

        @NotBlank
        @Size(max = 100)
        String token
) {
}
