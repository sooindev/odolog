package com.odolog.app.expense.dto.request;

import com.odolog.app.common.validation.InputLimits;
import com.odolog.app.expense.domain.ExpenseCategory;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

/** 보낸 칸만 바꿈. 금액은 비울 수 없어 비움 플래그 없음, 메모는 빈 문자열이 비움 */
public record ExpenseUpdateRequest(

        ExpenseCategory category,

        @PositiveOrZero
        @Max(InputLimits.MAX_AMOUNT)
        Integer amount,

        LocalDate expenseDate,

        @Size(max = 255)
        String memo
) {
}
