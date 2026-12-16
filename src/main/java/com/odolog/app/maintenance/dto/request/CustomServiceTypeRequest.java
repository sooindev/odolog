package com.odolog.app.maintenance.dto.request;

import com.odolog.app.common.validation.InputLimits;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

/** 만든 종류 등록·수정 공용. 수정도 전체 교체. 주기는 하나 이상(서비스) */
public record CustomServiceTypeRequest(

        @NotBlank
        @Size(max = InputLimits.MAX_SERVICE_TYPE_NAME)
        @Pattern(regexp = InputLimits.SINGLE_LINE_TEXT, message = "줄바꿈·제어 문자는 쓸 수 없습니다")
        String name,

        @Positive
        @Max(InputLimits.MAX_INTERVAL_KM)
        Integer intervalKm,

        @Positive
        @Max(InputLimits.MAX_INTERVAL_MONTHS)
        Integer intervalMonths
) {
}
