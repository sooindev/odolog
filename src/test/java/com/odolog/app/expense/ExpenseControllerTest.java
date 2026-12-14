package com.odolog.app.expense;

import com.odolog.app.common.auth.SessionConst;
import com.odolog.app.expense.domain.Expense;
import com.odolog.app.expense.domain.ExpenseCategory;
import com.odolog.app.expense.dto.request.ExpenseRegisterRequest;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(ExpenseController.class)
class ExpenseControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ExpenseService expenseService;

    private MockHttpSession loginSessionOf(Long userId) {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, userId);
        return session;
    }

    @Test
    @DisplayName("지출 목록은 페이지 형태로 반환한다")
    void findByVehiclePaged() throws Exception {
        Expense expense = new Expense(null, ExpenseCategory.INSURANCE, 900000, "KRW",
                LocalDate.of(2026, 3, 1), "자동차보험");
        when(expenseService.findByVehicle(eq(1L), eq("V10"), any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of(expense), PageRequest.of(0, 20), 1));

        mockMvc.perform(get("/api/vehicles/V10/expenses").session(loginSessionOf(1L)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items[0].category").value("INSURANCE"))
                .andExpect(jsonPath("$.items[0].amount").value(900000))
                .andExpect(jsonPath("$.items[0].currency").value("KRW"))
                .andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    @DisplayName("등록 성공은 201")
    void registerCreated() throws Exception {
        when(expenseService.register(eq(1L), eq("V10"), any(ExpenseRegisterRequest.class)))
                .thenReturn(new Expense(null, ExpenseCategory.TOLL, 3200, "KRW", LocalDate.of(2026, 3, 1), null));

        mockMvc.perform(post("/api/vehicles/V10/expenses").session(loginSessionOf(1L))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"category\":\"TOLL\",\"amount\":3200,\"expenseDate\":\"2026-03-01\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.category").value("TOLL"))
                .andExpect(jsonPath("$.memo").doesNotExist());
    }

    @Test
    @DisplayName("금액이 없으면 400 — 지출은 금액이 곧 기록")
    void registerWithoutAmountRejected() throws Exception {
        mockMvc.perform(post("/api/vehicles/V10/expenses").session(loginSessionOf(1L))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"category\":\"TOLL\",\"expenseDate\":\"2026-03-01\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.field").value("amount"));
        verifyNoInteractions(expenseService);
    }

    @Test
    @DisplayName("음수·소수 금액과 모르는 종류는 400")
    void registerRejectsBadValues() throws Exception {
        for (String body : List.of(
                "{\"category\":\"TOLL\",\"amount\":-1,\"expenseDate\":\"2026-03-01\"}",
                "{\"category\":\"TOLL\",\"amount\":0.5,\"expenseDate\":\"2026-03-01\"}",
                "{\"category\":\"NOT_A_CATEGORY\",\"amount\":1,\"expenseDate\":\"2026-03-01\"}")) {
            mockMvc.perform(post("/api/vehicles/V10/expenses").session(loginSessionOf(1L))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(body))
                    .andExpect(status().isBadRequest());
        }
        verifyNoInteractions(expenseService);
    }

    @Test
    @DisplayName("로그인하지 않으면 401")
    void withoutLogin() throws Exception {
        mockMvc.perform(get("/api/vehicles/V10/expenses")).andExpect(status().isUnauthorized());
    }
}
