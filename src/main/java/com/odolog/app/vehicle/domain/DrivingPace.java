package com.odolog.app.vehicle.domain;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Optional;

/**
 * 하루 평균 주행거리. 기록(정비·주유)의 날짜·주행거리로 계산
 * 주행거리 기준 정비의 예상 날짜용. 판정(지남·곧)에는 쓰지 않음
 *
 * @param km   기간 동안 달린 거리. 0 보다 큼
 * @param days 기간. MIN_SPAN_DAYS 이상
 */
public record DrivingPace(int km, long days) {

    /** 기록 한 점. 주행거리를 모르는 기록은 넣지 않음 */
    public record Reading(LocalDate date, int odometer) {
    }

    /** 최근 1년만. 오래전 습관이 지금 예상을 끌고 가지 않게 */
    static final int WINDOW_DAYS = 365;

    /** 첫 점과 끝 점 사이가 이보다 짧으면 말하지 않음 */
    static final int MIN_SPAN_DAYS = 30;

    /** 이보다 먼 예상은 말하지 않음. 거의 안 타는 차의 수십 년 뒤 날짜 방지 */
    static final int MAX_ESTIMATE_DAYS = 3650;

    /** 가장 이른 날의 가장 작은 값 → 가장 늦은 날의 가장 큰 값. 줄었거나 30일 미만이면 없음 */
    public static Optional<DrivingPace> of(List<Reading> readings, LocalDate today) {
        LocalDate from = today.minusDays(WINDOW_DAYS);
        Reading first = null;
        Reading last = null;

        for (Reading reading : readings) {
            if (reading.date().isBefore(from) || reading.date().isAfter(today)) {
                continue;
            }
            if (first == null || reading.date().isBefore(first.date())
                    || (reading.date().equals(first.date()) && reading.odometer() < first.odometer())) {
                first = reading;
            }
            if (last == null || reading.date().isAfter(last.date())
                    || (reading.date().equals(last.date()) && reading.odometer() > last.odometer())) {
                last = reading;
            }
        }

        if (first == null) {
            return Optional.empty();
        }
        long days = ChronoUnit.DAYS.between(first.date(), last.date());
        int km = last.odometer() - first.odometer();
        if (days < MIN_SPAN_DAYS || km <= 0) {
            return Optional.empty();
        }

        return Optional.of(new DrivingPace(km, days));
    }

    /** 남은 거리를 오늘부터 달렸을 때의 날. 올림이라 오늘은 나오지 않음. 너무 멀면 null */
    public LocalDate dateAfter(int remainingKm, LocalDate today) {
        if (remainingKm <= 0) {
            return null;
        }
        // 정수 올림. 실수 나눗셈이면 딱 맞는 날이 하루 밀림
        long needed = ((long) remainingKm * days + km - 1) / km;
        return needed > MAX_ESTIMATE_DAYS ? null : today.plusDays(needed);
    }
}
