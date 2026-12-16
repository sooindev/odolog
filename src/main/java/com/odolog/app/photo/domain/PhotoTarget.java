package com.odolog.app.photo.domain;

import java.util.Arrays;
import java.util.Optional;

/** 사진이 붙는 기록의 종류. 경로 조각은 각 기록 API 의 주소와 같음 */
public enum PhotoTarget {

    MAINTENANCE("maintenance-records"),
    FUEL("fuel-records"),
    EXPENSE("expenses");

    /** 컨트롤러 경로 변수의 허용 목록. 이 enum 과 같이 고침 */
    public static final String PATH_PATTERN = "maintenance-records|fuel-records|expenses";

    private final String path;

    PhotoTarget(String path) {
        this.path = path;
    }

    public static Optional<PhotoTarget> fromPath(String path) {
        return Arrays.stream(values()).filter(target -> target.path.equals(path)).findFirst();
    }
}
