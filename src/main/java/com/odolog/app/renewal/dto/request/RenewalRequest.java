package com.odolog.app.renewal.dto.request;

import com.odolog.app.common.validation.InputLimits;
import com.odolog.app.renewal.domain.RenewalKind;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

/** 등록·수정 공용. 수정도 전체 교체(칸 넷을 늘 함께), 비운 칸이 곧 지움 */
public record RenewalRequest(

        @NotNull
        RenewalKind kind,

        // 기타면 필수. 종류에 따라 갈려 서비스가 봄
        @Size(max = InputLimits.MAX_RENEWAL_NAME)
        @Pattern(regexp = InputLimits.SINGLE_LINE_TEXT, message = "줄바꿈·제어 문자는 쓸 수 없습니다")
        String name,

        @NotNull
        LocalDate dueDate,

        /** 없으면 한 번뿐 */
        @Positive
        @Max(InputLimits.MAX_INTERVAL_MONTHS)
        Integer repeatMonths
) {
}
