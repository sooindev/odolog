package com.odolog.app.expense.dto.request;

import com.odolog.app.common.validation.InputLimits;
import com.odolog.app.expense.domain.ExpenseCategory;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record ExpenseRegisterRequest(

        @NotNull
        ExpenseCategory category,

        // 지출은 금액이 곧 기록이라 필수(정비·주유와 다름)
        @NotNull
        @PositiveOrZero
        @Max(InputLimits.MAX_AMOUNT)
        Integer amount,

        @NotNull
        LocalDate expenseDate,

        @Size(max = 255)
        String memo
) {
}
