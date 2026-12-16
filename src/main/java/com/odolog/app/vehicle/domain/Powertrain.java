package com.odolog.app.vehicle.domain;

import jakarta.persistence.AttributeConverter;

/**
 * 동력. 어떤 기록(주유·충전)을 받는지 정함
 * 일반 하이브리드는 주유만 하므로 연료
 */
public enum Powertrain {

    COMBUSTION,
    ELECTRIC,
    PLUG_IN_HYBRID;

    /** 이름 그대로 문자열 저장. CHECK 없는 varchar 를 얻기 위한 변환기 */
    public static class Converter implements AttributeConverter<Powertrain, String> {

        @Override
        public String convertToDatabaseColumn(Powertrain value) {
            return value == null ? null : value.name();
        }

        @Override
        public Powertrain convertToEntityAttribute(String value) {
            return value == null ? null : Powertrain.valueOf(value);
        }
    }
}
