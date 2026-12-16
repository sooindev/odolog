package com.odolog.app.fuel.domain;

import com.odolog.app.vehicle.domain.Powertrain;
import jakarta.persistence.AttributeConverter;

import java.math.BigDecimal;

/**
 * 기록이 넣은 에너지. 주유(L)·충전(kWh)
 * 연비 구간은 에너지마다 따로 순회. 섞으면 주유량과 충전량을 더하게 됨
 *
 * @param minRealistic 효율 하한(km/L 또는 km/kWh). 미만은 입력 오류
 * @param maxRealistic 효율 상한
 */
public enum Energy {

    FUEL(BigDecimal.valueOf(2), BigDecimal.valueOf(50)),
    ELECTRIC(BigDecimal.valueOf(1), BigDecimal.valueOf(15));

    private final BigDecimal minRealistic;
    private final BigDecimal maxRealistic;

    Energy(BigDecimal minRealistic, BigDecimal maxRealistic) {
        this.minRealistic = minRealistic;
        this.maxRealistic = maxRealistic;
    }

    /** 물리적으로 불가능한 효율 여부. 미계산이면 false */
    public boolean isImpossible(BigDecimal efficiency) {
        return efficiency != null
                && (efficiency.compareTo(maxRealistic) > 0 || efficiency.compareTo(minRealistic) < 0);
    }

    /** 그 동력의 차가 받는 기록인지 */
    public boolean allowedFor(Powertrain powertrain) {
        return switch (powertrain) {
            case COMBUSTION -> this == FUEL;
            case ELECTRIC -> this == ELECTRIC;
            case PLUG_IN_HYBRID -> true;
        };
    }

    /** 칸을 안 보냈을 때. 전기차는 충전, 나머지는 주유(옛 앱의 요청이 그대로 통하게) */
    public static Energy defaultFor(Powertrain powertrain) {
        return powertrain == Powertrain.ELECTRIC ? ELECTRIC : FUEL;
    }

    /** 이름 그대로 문자열 저장. CHECK 없는 varchar 를 얻기 위한 변환기 */
    public static class Converter implements AttributeConverter<Energy, String> {

        @Override
        public String convertToDatabaseColumn(Energy value) {
            return value == null ? null : value.name();
        }

        @Override
        public Energy convertToEntityAttribute(String value) {
            return value == null ? null : Energy.valueOf(value);
        }
    }
}
