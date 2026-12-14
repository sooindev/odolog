package com.odolog.app.vehicle.domain;

import jakarta.persistence.AttributeConverter;

/**
 * 차체 색. 화면이 이 값으로 차량 머리말의 빛을 고름
 * 자유 색값이 아니라 목록인 이유: 두 테마에서 글자 대비를 미리 맞춰 둔 색만 쓰기 위해
 */
public enum VehicleColor {

    WHITE,
    SILVER,
    GRAY,
    BLACK,
    RED,
    BLUE,
    GREEN,
    YELLOW,
    ORANGE,
    BROWN;

    /** 이름 그대로 문자열 저장. CHECK 없는 varchar 를 얻기 위한 변환기 */
    public static class Converter implements AttributeConverter<VehicleColor, String> {

        @Override
        public String convertToDatabaseColumn(VehicleColor value) {
            return value == null ? null : value.name();
        }

        @Override
        public VehicleColor convertToEntityAttribute(String value) {
            return value == null ? null : VehicleColor.valueOf(value);
        }
    }
}
