package com.odolog.app.maintenance.dto.request;

import com.odolog.app.maintenance.domain.ServiceType;
import com.odolog.app.common.validation.InputLimits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record MaintenanceRecordRegisterRequest(

        @NotNull
        ServiceType type,

        /** 만든 종류의 공개 id. 있으면 type 은 OTHER 여야 함 */
        @Size(max = 12)
        String customTypeId,

        @Size(max = 255)
        String description,

        // 비용·주행거리는 선택. 모르면 비움(0 으로 채우지 않음)
        @PositiveOrZero
        @Max(InputLimits.MAX_AMOUNT)
        Integer cost,

        @PositiveOrZero
        @Max(InputLimits.MAX_ODOMETER)
        Integer serviceOdometer,

        @NotNull
        LocalDate serviceDate
) {

    /** 만든 종류 없이 */
    public MaintenanceRecordRegisterRequest(ServiceType type, String description, Integer cost,
                                            Integer serviceOdometer, LocalDate serviceDate) {
        this(type, null, description, cost, serviceOdometer, serviceDate);
    }
}
