package com.odolog.app.account;

import tools.jackson.databind.ObjectMapper;
import com.odolog.app.account.dto.request.WithdrawRequest;
import com.odolog.app.account.dto.response.AccountExportResponse;
import com.odolog.app.account.dto.response.AccountRestoreResponse;
import com.odolog.app.common.auth.LoginSessionRegistry;
import com.odolog.app.common.auth.SessionConst;
import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.AuthenticationFailedException;
import com.odolog.app.common.exception.type.InvalidRequestException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AccountController.class)
class AccountControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private AccountWithdrawalService accountWithdrawalService;

    @MockitoBean
    private AccountExportService accountExportService;

    @MockitoBean
    private AccountRestoreService accountRestoreService;

    @MockitoBean
    private LoginSessionRegistry sessionRegistry;

    @Test
    @DisplayName("탈퇴에 성공하면 204이고 세션이 끊긴다")
    void withdrawSuccess() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(delete("/api/users/me")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new WithdrawRequest("password1234"))))
                .andExpect(status().isNoContent());

        // 세션 무효화. 남으면 다음 요청 500
        assertThat(session.isInvalid()).isTrue();
        // 다른 기기 세션까지
        verify(sessionRegistry).invalidateAll(1L);
    }

    @Test
    @DisplayName("로그인하지 않고 탈퇴하려 하면 401")
    void withdrawWithoutLogin() throws Exception {
        mockMvc.perform(delete("/api/users/me")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new WithdrawRequest("password1234"))))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("비밀번호가 틀리면 401이고 세션은 그대로다")
    void withdrawWrongPassword() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        doThrow(new AuthenticationFailedException(ErrorCode.WRONG_PASSWORD, "현재 비밀번호가 올바르지 않습니다."))
                .when(accountWithdrawalService).withdraw(any(), any());

        mockMvc.perform(delete("/api/users/me")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new WithdrawRequest("wrongpassword"))))
                .andExpect(status().isUnauthorized());

        assertThat(session.isInvalid()).isFalse();
    }

    @Test
    @DisplayName("비밀번호를 보내지 않으면 400")
    void withdrawWithoutPassword() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(delete("/api/users/me")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("내보내기는 계정의 기록 전부를 내려준다")
    void exportSuccess() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        AccountExportResponse response = new AccountExportResponse(
                java.time.OffsetDateTime.of(2026, 9, 21, 12, 0, 0, 0, java.time.ZoneOffset.ofHours(9)),
                new AccountExportResponse.UserData("me@odolog.com", "닉네임", null),
                java.util.List.of(), java.util.List.of());
        when(accountExportService.export(eq(1L), any())).thenReturn(response);

        mockMvc.perform(get("/api/users/me/export").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.user.email").value("me@odolog.com"))
                // 오프셋까지. 없으면 파일 안의 시각끼리 비교할 수 없음
                .andExpect(jsonPath("$.exportedAt").value("2026-09-21T12:00:00+09:00"))
                .andExpect(jsonPath("$.vehicles").isArray());
    }

    @Test
    @DisplayName("로그인하지 않으면 내보내기는 401")
    void exportRequiresLogin() throws Exception {
        mockMvc.perform(get("/api/users/me/export"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("가져오기는 로그인한 사용자 id 로 서비스에 넘기고 결과 일곱 수를 돌려준다")
    void restoreSuccess() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);
        when(accountRestoreService.restore(eq(1L), any()))
                .thenReturn(new AccountRestoreResponse(1, 2, 3, 0, 4, 1, 5, 2, 0));

        mockMvc.perform(post("/api/users/me/restore")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"vehicles":[{"plateNumber":"12가3456","manufacturer":"기아","modelName":"카니발",
                                 "modelYear":null,"odometer":30000,"maintenanceRecords":[],"fuelRecords":[]}]}
                                """))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.addedVehicles").value(1))
                .andExpect(jsonPath("$.skippedRecords").value(4));
    }

    @Test
    @DisplayName("로그인하지 않으면 가져오기는 401")
    void restoreRequiresLogin() throws Exception {
        mockMvc.perform(post("/api/users/me/restore")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"vehicles\":[]}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("파일 속 모델명에 줄바꿈이 있으면 400 — 등록과 같은 한 줄 규칙")
    void restoreRejectsMultilineName() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(post("/api/users/me/restore")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"vehicles":[{"plateNumber":"12가3456","manufacturer":"기아","modelName":"카니\\n발",
                                 "modelYear":null,"odometer":30000,"maintenanceRecords":[],"fuelRecords":[]}]}
                                """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));

        verifyNoInteractions(accountRestoreService);
    }

    @Test
    @DisplayName("상한을 넘은 파일은 400 IMPORT_TOO_LARGE — 화면이 이유를 말할 수 있게")
    void restoreTooLarge() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);
        when(accountRestoreService.restore(eq(1L), any()))
                .thenThrow(new InvalidRequestException(ErrorCode.IMPORT_TOO_LARGE, "차량 50대까지"));

        mockMvc.perform(post("/api/users/me/restore")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"vehicles\":[]}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("IMPORT_TOO_LARGE"));
    }
}
