package com.odolog.app.expense.dto.response;

import com.odolog.app.expense.domain.Expense;
import com.odolog.app.expense.domain.ExpenseCategory;

import java.time.LocalDate;

public record ExpenseResponse(
        /** 공개 id(12자) */
        String id,
        ExpenseCategory category,
        int amount,
        String currency,
        LocalDate expenseDate,
        /** 안 적었으면 null */
        String memo
) {

    public static ExpenseResponse from(Expense expense) {
        return new ExpenseResponse(
                expense.getPublicId(),
                expense.getCategory(),
                expense.getAmount(),
                expense.getCurrency(),
                expense.getExpenseDate(),
                expense.getMemo()
        );
    }
}
