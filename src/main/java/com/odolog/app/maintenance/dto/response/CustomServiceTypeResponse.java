package com.odolog.app.maintenance.dto.response;

import com.odolog.app.maintenance.domain.CustomServiceType;

public record CustomServiceTypeResponse(
        /** 공개 id(12자) */
        String id,
        String name,
        /** km·개월 중 하나는 있음 */
        Integer intervalKm,
        Integer intervalMonths
) {

    public static CustomServiceTypeResponse from(CustomServiceType type) {
        return new CustomServiceTypeResponse(type.getPublicId(), type.getName(),
                type.getIntervalKm(), type.getIntervalMonths());
    }
}
