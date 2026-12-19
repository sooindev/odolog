package com.odolog.app.share.dto.request;

import com.odolog.app.common.validation.InputLimits;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** 공유 초대. 주소 규칙은 가입과 동일 */
public record ShareInviteRequest(

        @NotBlank
        @Email
        @Size(max = InputLimits.MAX_EMAIL_LENGTH)
        @Pattern(regexp = InputLimits.EMAIL_CHARS)
        String email
) {
}
