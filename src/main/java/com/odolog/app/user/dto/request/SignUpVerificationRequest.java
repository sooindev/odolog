package com.odolog.app.user.dto.request;

import com.odolog.app.common.validation.InputLimits;
import com.odolog.app.user.domain.Language;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** 가입 확인 링크 요청. 가입 여부와 무관하게 같은 응답 */
public record SignUpVerificationRequest(

        @NotBlank
        @Email
        @Size(max = InputLimits.MAX_EMAIL_LENGTH)
        @Pattern(regexp = InputLimits.EMAIL_CHARS)
        String email,

        // 메일의 언어. 선택, 없으면 한국어
        Language language
) {
}
