package com.odolog.app.fuel.dto.response;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * 차량 한 대의 주유·충전 요약
 * 평균 = 구간 거리 합 ÷ 구간 주유량 합. 첫 주유량 제외
 * 건수·비용·주행은 주유와 충전을 합친 값, 주유량·연비·기준점은 주유만(옛 앱이 읽는 칸 그대로). 충전은 electric
 */
public record FuelSummaryResponse(
        int recordCount,
        /** 총 유류비(통화의 최소 단위). 사용자 통화로 금액을 적은 기록이 없으면 null(0원과 구분) */
        Long totalCost,
        /** totalCost 의 통화(사용자 설정) */
        String currency,
        /** 통화가 달라 totalCost 에서 뺀 기록 수 */
        int otherCurrencyRecordCount,
        /** 주유량 합. 주유량을 적은 기록이 없으면 null */
        BigDecimal totalLiters,
        /** 첫 기록부터 마지막 기록까지 달린 거리(km). 연비 초기화와 무관. 2건 미만이면 null */
        Integer totalDistance,
        /** 평균 연비. 계산 불가면 null */
        BigDecimal averageEfficiency,

        /** 최근 주유 기록의 공개 id. 없으면 null. 연비 초기화 대상 */
        String latestRecordId,
        /** 적용 중인 기준점 id. 없으면 null */
        String resetPointId,

        /** 기록 누락으로 보여 평균에서 뺀 구간 수 */
        int longSegmentCount,

        /** 불가능한 값이라 평균에서 뺀 구간 수. 고치는 방법이 달라 위와 별도 집계 */
        int excludedSegmentCount,

        /** 최근 구간 연비(오래된 것부터). 평균에서 뺀 구간 제외 */
        List<TrendPoint> trend,

        /** 충전 기록의 같은 계산(전비 km/kWh). 주유와 구간을 섞지 않음 */
        ElectricSummary electric
) {

    /**
     * 충전만의 요약. 칸의 뜻은 바깥의 주유 칸과 같음
     *
     * @param totalKwh 충전량 합. 적은 기록이 없으면 null
     * @param averageEfficiency 평균 전비(km/kWh). 계산 불가면 null
     */
    public record ElectricSummary(int recordCount, BigDecimal totalKwh, BigDecimal averageEfficiency,
                                  String latestRecordId, String resetPointId,
                                  int longSegmentCount, int excludedSegmentCount, List<TrendPoint> trend) {
    }

    public record TrendPoint(LocalDate fueledAt, BigDecimal efficiency) {
    }
}
