package com.odolog.app.user.dto.request;

import com.odolog.app.common.validation.InputLimits;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** 새 주소로 확인 링크 요청. 주소 규칙은 가입과 동일 */
public record EmailChangeRequest(

        @NotBlank
        @Email
        @Size(max = InputLimits.MAX_EMAIL_LENGTH)
        @Pattern(regexp = InputLimits.EMAIL_CHARS)
        String newEmail,

        @NotBlank
        @Size(max = InputLimits.MAX_PASSWORD_LENGTH)
        String currentPassword
) {
}
