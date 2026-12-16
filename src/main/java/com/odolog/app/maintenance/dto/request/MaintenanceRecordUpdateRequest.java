package com.odolog.app.maintenance.dto.request;

import com.odolog.app.maintenance.domain.ServiceType;
import com.odolog.app.common.validation.InputLimits;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record MaintenanceRecordUpdateRequest(

        /** 보내면 customTypeId 와 한 짝으로 바뀜(customTypeId 가 없으면 만든 종류를 뗌) */
        ServiceType type,

        /** 만든 종류. type 과 함께만, type 은 OTHER */
        @Size(max = 12)
        String customTypeId,

        @Size(max = 255)
        String description,

        @PositiveOrZero
        @Max(InputLimits.MAX_AMOUNT)
        Integer cost,

        @PositiveOrZero
        @Max(InputLimits.MAX_ODOMETER)
        Integer serviceOdometer,
        LocalDate serviceDate,

        /** 비용 비움. 키 없음과 null 이 같게 도착해 플래그 별도(주유와 같은 방식) */
        Boolean clearCost,

        /** 주행거리 비움 */
        Boolean clearServiceOdometer
) {

    /** 만든 종류 없이 */
    public MaintenanceRecordUpdateRequest(ServiceType type, String description, Integer cost,
                                          Integer serviceOdometer, LocalDate serviceDate,
                                          Boolean clearCost, Boolean clearServiceOdometer) {
        this(type, null, description, cost, serviceOdometer, serviceDate, clearCost, clearServiceOdometer);
    }
}
