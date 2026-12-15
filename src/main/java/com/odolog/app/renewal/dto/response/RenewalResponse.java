package com.odolog.app.renewal.dto.response;

import com.odolog.app.renewal.domain.Renewal;
import com.odolog.app.renewal.domain.RenewalKind;

import java.time.LocalDate;

/** 판정(지남·곧)과 남은 날은 사용자의 오늘 기준 서버 계산 */
public record RenewalResponse(
        /** 공개 id(12자) */
        String id,
        RenewalKind kind,
        /** 직접 붙인 이름. 기타가 아니면 없을 수 있음 */
        String name,
        LocalDate dueDate,
        /** 없으면 한 번뿐 */
        Integer repeatMonths,
        boolean overdue,
        boolean dueSoon,
        /** 지났으면 음수 */
        int remainingDays
) {

    public static RenewalResponse of(Renewal renewal, LocalDate today) {
        return new RenewalResponse(
                renewal.getPublicId(),
                renewal.getKind(),
                renewal.getName(),
                renewal.getDueDate(),
                renewal.getRepeatMonths(),
                renewal.isOverdue(today),
                renewal.isDueSoon(today),
                renewal.remainingDays(today));
    }
}
