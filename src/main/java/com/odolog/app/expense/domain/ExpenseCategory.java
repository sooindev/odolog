package com.odolog.app.expense.domain;

/**
 * 정비·주유 밖의 지출 종류
 * 선언 순서 = 화면 선택 목록 순서. STRING 저장이라 순서 변경 안전
 */
public enum ExpenseCategory {

    // 정기적으로 내는 것
    INSURANCE,
    TAX,
    INSPECTION,
    FINANCE,

    // 운행하며 드는 것
    PARKING,
    TOLL,
    WASH,
    FINE,
    ACCESSORY,

    OTHER
}
