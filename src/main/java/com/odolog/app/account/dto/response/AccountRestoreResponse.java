package com.odolog.app.account.dto.response;

/**
 * 복원 결과. 추가·병합·건너뜀 수
 * 말없이 건너뛰면 다시 누르게 되므로 개수 공개
 */
public record AccountRestoreResponse(
        int addedVehicles,
        int addedMaintenanceRecords,
        int addedFuelRecords,
        /** 같은 번호판이 있어 그 차에 기록·주기를 실제로 붙인 차량 수. 전부 건너뛴 차는 세지 않음 */
        int mergedVehicles,
        /** 이미 같은 기록이 있어 건너뛴 수 */
        int skippedRecords,
        /**
         * 되살린 차량별 주기 수
         * 이미 설정된 종류는 유지
         */
        int addedServiceIntervals,
        int addedExpenses,
        int addedRenewals,
        /** 새로 만든 정비 종류 수. 같은 이름이 있으면 그것을 씀(주기는 그대로) */
        int addedServiceTypes
) {
}
