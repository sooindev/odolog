package com.odolog.app.user;

import tools.jackson.databind.ObjectMapper;
import com.odolog.app.common.auth.LoginSessionRegistry;
import com.odolog.app.common.auth.SessionConst;
import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.AuthenticationFailedException;
import com.odolog.app.user.dto.request.EmailChangeConfirmRequest;
import com.odolog.app.user.dto.request.EmailChangeRequest;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.ArgumentMatchers.same;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(EmailChangeController.class)
class EmailChangeControllerTest {

    private static final String TOKEN = "a".repeat(43);

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private EmailChangeService emailChangeService;

    @MockitoBean
    private LoginSessionRegistry sessionRegistry;

    @Test
    @DisplayName("링크 요청은 세션의 사용자로 하고 204 에 본문이 없다")
    void requestUsesSessionUser() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);
        EmailChangeRequest request = new EmailChangeRequest("new@odolog.com", "password1234");

        mockMvc.perform(post("/api/users/me/email-change")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isNoContent())
                .andExpect(content().string(""));

        verify(emailChangeService).request(1L, request);
    }

    @Test
    @DisplayName("로그인하지 않았으면 401 LOGIN_REQUIRED")
    void requestRequiresLogin() throws Exception {
        mockMvc.perform(post("/api/users/me/email-change")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new EmailChangeRequest("new@odolog.com", "password1234"))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("LOGIN_REQUIRED"));

        verifyNoInteractions(emailChangeService);
    }

    @Test
    @DisplayName("악센트가 섞인 새 주소는 서비스에 닿기 전에 400 — 가입과 같은 주소 규칙")
    void requestRejectsNonAsciiEmail() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(post("/api/users/me/email-change")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new EmailChangeRequest("kím@odolog.com", "password1234"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.field").value("newEmail"));

        verify(emailChangeService, never()).request(any(), any());
    }

    @Test
    @DisplayName("확정은 로그인 없이도 되고, 바뀐 사용자의 세션을 끊는다")
    void confirmWithoutSession() throws Exception {
        when(emailChangeService.confirm(TOKEN)).thenReturn(1L);

        mockMvc.perform(post("/api/users/email-change/confirm")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new EmailChangeConfirmRequest(TOKEN))))
                .andExpect(status().isNoContent());

        verify(sessionRegistry).invalidateOthers(eq(1L), isNull());
    }

    @Test
    @DisplayName("링크를 연 브라우저의 세션은 남긴다")
    void confirmKeepsCurrentSession() throws Exception {
        when(emailChangeService.confirm(TOKEN)).thenReturn(1L);
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(post("/api/users/email-change/confirm")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new EmailChangeConfirmRequest(TOKEN))))
                .andExpect(status().isNoContent());

        verify(sessionRegistry).invalidateOthers(eq(1L), same(session));
    }

    @Test
    @DisplayName("쓸 수 없는 링크면 401 EMAIL_CHANGE_LINK_INVALID 이고 세션은 건드리지 않는다")
    void confirmInvalidLink() throws Exception {
        when(emailChangeService.confirm(TOKEN)).thenThrow(
                new AuthenticationFailedException(ErrorCode.EMAIL_CHANGE_LINK_INVALID, "만료"));

        mockMvc.perform(post("/api/users/email-change/confirm")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new EmailChangeConfirmRequest(TOKEN))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("EMAIL_CHANGE_LINK_INVALID"));

        verifyNoInteractions(sessionRegistry);
    }
}
