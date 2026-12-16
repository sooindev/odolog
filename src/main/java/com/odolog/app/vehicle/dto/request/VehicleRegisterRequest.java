package com.odolog.app.vehicle.dto.request;

import com.odolog.app.common.validation.InputLimits;
import com.odolog.app.vehicle.domain.Powertrain;
import com.odolog.app.vehicle.domain.VehicleColor;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

public record VehicleRegisterRequest(

        @NotBlank
        @Size(max = 20)
        @Pattern(regexp = InputLimits.SINGLE_LINE_TEXT, message = "줄바꿈·제어 문자는 쓸 수 없습니다")
        String plateNumber,

        @NotBlank
        @Size(max = 50)
        @Pattern(regexp = InputLimits.SINGLE_LINE_TEXT, message = "줄바꿈·제어 문자는 쓸 수 없습니다")
        String manufacturer,

        @NotBlank
        @Size(max = 100)
        @Pattern(regexp = InputLimits.SINGLE_LINE_TEXT, message = "줄바꿈·제어 문자는 쓸 수 없습니다")
        String modelName,

        // 연식 범위. 화면과 같은 제한
        @NotNull
        @Min(1900)
        @Max(2100)
        Integer modelYear,

        // 지금 계기판 값. 타던 차가 0km 로 시작하면 첫 기록부터 급증 판정·다음 정비가 어긋남
        @NotNull
        @PositiveOrZero
        @Max(InputLimits.MAX_ODOMETER)
        Integer odometer,

        // 차체 색. 선택
        VehicleColor color,

        // 동력. 안 보내면 연료
        Powertrain powertrain
) {

    /** 동력 칸이 생기기 전의 생성자 */
    public VehicleRegisterRequest(String plateNumber, String manufacturer, String modelName,
                                  Integer modelYear, Integer odometer, VehicleColor color) {
        this(plateNumber, manufacturer, modelName, modelYear, odometer, color, null);
    }

    /** 색 칸이 생기기 전의 생성자 */
    public VehicleRegisterRequest(String plateNumber, String manufacturer, String modelName,
                                  Integer modelYear, Integer odometer) {
        this(plateNumber, manufacturer, modelName, modelYear, odometer, null, null);
    }
}
