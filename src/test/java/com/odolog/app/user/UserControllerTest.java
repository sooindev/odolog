package com.odolog.app.user;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.odolog.app.common.auth.LoginAttemptLimiter;
import com.odolog.app.common.auth.LoginSessionRegistry;
import com.odolog.app.common.auth.SessionConst;
import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.AuthenticationFailedException;
import com.odolog.app.common.exception.type.ConflictException;
import com.odolog.app.common.exception.type.TooManyRequestsException;
import com.odolog.app.user.domain.User;
import com.odolog.app.user.dto.request.ChangePasswordRequest;
import com.odolog.app.user.dto.request.LoginRequest;
import com.odolog.app.user.dto.request.SignUpRequest;
import jakarta.servlet.http.HttpSession;
import org.hibernate.exception.ConstraintViolationException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.servlet.MockMvc;

import java.sql.SQLException;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.same;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(UserController.class)
@Import(LoginService.class)
class UserControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private UserService userService;

    // 컨트롤러가 직접 주입받는 컴포넌트. @WebMvcTest 미포함이라 목으로 대체
    @MockitoBean
    private LoginAttemptLimiter attemptLimiter;

    @MockitoBean
    private LoginSessionRegistry sessionRegistry;

    @Test
    @DisplayName("가입 시도가 한도를 넘으면 429를 반환한다")
    void signUpTooManyAttempts() throws Exception {
        // 가입 409 로 인한 주소 대량 조회를 IP 로 차단
        doThrow(new TooManyRequestsException(ErrorCode.TOO_MANY_SIGNUP_ATTEMPTS, "회원가입 시도가 너무 많습니다. 10분 후 다시 시도해 주세요.", 10))
                .when(attemptLimiter).acquire(any(), any(), any());

        SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", "닉네임", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.message").value(
                        "회원가입 시도가 너무 많습니다. 10분 후 다시 시도해 주세요."))
                // 화면은 문장이 아니라 코드와 분으로 자기 언어의 문구를 만듦
                .andExpect(jsonPath("$.code").value("TOO_MANY_SIGNUP_ATTEMPTS"))
                .andExpect(jsonPath("$.retryAfterMinutes").value(10));
    }

    @Test
    @DisplayName("회원가입 성공 시 201과 사용자 정보를 반환한다")
    void signUpSuccess() throws Exception {
        User user = new User("test@odolog.com", "encoded", "닉네임");
        ReflectionTestUtils.setField(user, "id", 1L);
        when(userService.signUp(any())).thenReturn(user);

        SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", "닉네임", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.email").value("test@odolog.com"))
                .andExpect(jsonPath("$.nickname").value("닉네임"));

        // 용도 접두사가 빠지면 다른 용도의 키와 섞임(규칙 15)
        verify(attemptLimiter).acquire(eq("signup:127.0.0.1"), eq(ErrorCode.TOO_MANY_SIGNUP_ATTEMPTS), any());
    }

    @Test
    @DisplayName("줄바꿈이 든 닉네임은 가입에서도 400 — 수정과 같은 규칙")
    void signUpRejectsNewlineNickname() throws Exception {
        SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", "첫줄\n둘째줄", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest());

        verify(userService, never()).signUp(any());
    }

    @Test
    @DisplayName("이미 가입된 이메일이면 409")
    void signUpDuplicateEmail() throws Exception {
        when(userService.signUp(any())).thenThrow(new ConflictException(ErrorCode.EMAIL_DUPLICATE, "이미 가입된 이메일입니다."));

        SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", "닉네임", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isConflict());
    }

    @Test
    @DisplayName("로그인 성공 시 세션에 사용자 id가 저장되고 세션 id가 바뀐다")
    void loginSuccessStoresSessionAndRotatesId() throws Exception {
        User user = new User("test@odolog.com", "encoded", "닉네임");
        ReflectionTestUtils.setField(user, "id", 1L);
        when(userService.login(any(), any())).thenReturn(user);
        when(userService.isPasswordCurrent(1L, "encoded")).thenReturn(true);

        LoginRequest request = new LoginRequest("test@odolog.com", "password1234");
        // 로그인 전부터 있던 세션. 고정 공격으로 심어 둔 id 일 수 있음
        MockHttpSession before = new MockHttpSession();
        String beforeId = before.getId();

        var result = mockMvc.perform(post("/api/users/login")
                        .session(before)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isOk())
                .andReturn();

        // 숫자 id 미포함(규칙 9-1)
        assertThat(result.getResponse().getContentAsString()).doesNotContain("\"id\"");

        HttpSession session = result.getRequest().getSession(false);
        assertThat(session).isNotNull();
        assertThat(session.getAttribute(SessionConst.LOGIN_USER_ID)).isEqualTo(1L);
        assertThat(session.getId()).isNotEqualTo(beforeId);
        // 비밀번호 변경 시 종료 대상 목록에 등록
        verify(sessionRegistry).register(eq(1L), same(session));
        // 성공한 로그인은 IP 한도를 깎지 않음
        verify(attemptLimiter).refund("login-ip:127.0.0.1");
    }

    @Test
    @DisplayName("맞춰 보는 동안 비밀번호가 바뀌었으면 저장한 세션을 버리고 401")
    void loginDiscardsSessionWhenPasswordChangedMeanwhile() throws Exception {
        User user = new User("test@odolog.com", "encoded", "닉네임");
        ReflectionTestUtils.setField(user, "id", 1L);
        when(userService.login(any(), any())).thenReturn(user);
        // 재설정·탈퇴가 그 사이 커밋됨
        when(userService.isPasswordCurrent(1L, "encoded")).thenReturn(false);

        var result = mockMvc.perform(post("/api/users/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest("test@odolog.com", "password1234"))))
                .andExpect(status().isUnauthorized())
                .andReturn();

        assertThat(result.getRequest().getSession(false)).isNull();
        verify(attemptLimiter, never()).refund(any());
    }

    @Test
    @DisplayName("계정 쪽 잠금으로 거절된 로그인은 IP 집계에서 되돌린다 — 비밀번호를 맞춰 보지도 않은 시도")
    void loginRefundsIpWhenAccountLocked() throws Exception {
        when(userService.login(any(), any()))
                .thenThrow(new TooManyRequestsException(ErrorCode.TOO_MANY_LOGIN_ATTEMPTS, "로그인 시도가 너무 많습니다. 10분 후 다시 시도해 주세요.", 10));

        mockMvc.perform(post("/api/users/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest("test@odolog.com", "password1234"))))
                .andExpect(status().isTooManyRequests());

        verify(attemptLimiter).refund("login-ip:127.0.0.1");
    }

    @Test
    @DisplayName("로그인은 IP 단위로도 센다")
    void loginCountsPerIp() throws Exception {
        when(userService.login(any(), any()))
                .thenThrow(new AuthenticationFailedException(ErrorCode.LOGIN_FAILED, "이메일 또는 비밀번호가 올바르지 않습니다."));

        mockMvc.perform(post("/api/users/login")
                        .with(request -> {
                            request.setRemoteAddr("203.0.113.7");
                            return request;
                        })
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(new LoginRequest("test@odolog.com", "wrong"))))
                .andExpect(status().isUnauthorized());

        verify(attemptLimiter).acquireShared(eq("login-ip:203.0.113.7"), eq(ErrorCode.TOO_MANY_LOGIN_ATTEMPTS), any());
        // 실패는 IP 집계에 남김
        verify(attemptLimiter, never()).refund(any());
    }

    @Test
    @DisplayName("로그인 실패(이메일/비밀번호 불일치)면 401")
    void loginFailure() throws Exception {
        when(userService.login(any(), any()))
                .thenThrow(new AuthenticationFailedException(ErrorCode.LOGIN_FAILED, "이메일 또는 비밀번호가 올바르지 않습니다."));

        LoginRequest request = new LoginRequest("test@odolog.com", "wrongpassword");

        mockMvc.perform(post("/api/users/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("악센트·전각 문자가 섞인 이메일은 서비스에 닿기 전에 400 — 시도 횟수 우회 차단")
    void loginRejectsNonAsciiEmail() throws Exception {
        // DB(unicode_ci)는 kím@x.com 을 kim@x.com 과 같게 봐서, 받으면 철자마다 따로 10번씩 대입 가능
        for (String email : new String[]{"kím@odolog.com", "ｋim@odolog.com"}) {
            mockMvc.perform(post("/api/users/login")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(new LoginRequest(email, "password1234"))))
                    .andExpect(status().isBadRequest());
        }

        verify(userService, never()).login(any(), any());
    }

    @Test
    @DisplayName("로그인하지 않고 /me 를 조회하면 401")
    void meWithoutLogin() throws Exception {
        mockMvc.perform(get("/api/users/me"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("로그인한 상태로 /me 를 조회하면 200과 내 정보를 반환한다")
    void meWithLogin() throws Exception {
        User user = new User("test@odolog.com", "encoded", "닉네임");
        ReflectionTestUtils.setField(user, "id", 1L);
        when(userService.findById(1L)).thenReturn(user);

        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(get("/api/users/me").session(session))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("닉네임"));
    }

    @Test
    @DisplayName("닉네임을 빈 문자열로 수정하려 하면 400")
    void updateProfileBlankNickname() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(patch("/api/users/me")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nickname\":\"\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"))
                .andExpect(jsonPath("$.field").value("nickname"));
    }

    @Test
    @DisplayName("없는 단위 체계는 서비스에 닿기 전에 400")
    void updateProfileUnknownUnitSystem() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(patch("/api/users/me")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"unitSystem\":\"MPH\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("unitSystem: 값의 형식이 올바르지 않습니다."))
                .andExpect(jsonPath("$.code").value("MALFORMED_BODY"))
                .andExpect(jsonPath("$.field").value("unitSystem"));

        verify(userService, never()).updateProfile(any(), any());
    }

    @Test
    @DisplayName("중복 검사를 통과한 뒤 DB 유니크 제약에 막히면 500이 아니라 409")
    void signUpLosesRaceToUniqueConstraint() throws Exception {
        // existsByEmail 과 save 사이에 다른 요청이 끼어든 상황
        ConstraintViolationException unique = new ConstraintViolationException(
                "Duplicate entry", new SQLException("duplicate"),
                ConstraintViolationException.ConstraintKind.UNIQUE, "uk_users_email");

        when(userService.signUp(any()))
                .thenThrow(new DataIntegrityViolationException("could not execute statement", unique));

        SignUpRequest request = new SignUpRequest("test@odolog.com", "password123", "닉네임", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isConflict());
    }

    @Test
    @DisplayName("비밀번호 변경에 성공하면 204이고 본문이 없다")
    void changePasswordSuccess() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(patch("/api/users/me/password")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("oldpassword", "newpassword1234"))))
                .andExpect(status().isNoContent());

        // 다른 기기 세션만 종료, 현재 세션 유지
        verify(sessionRegistry).invalidateOthers(eq(1L), same(session));
    }

    @Test
    @DisplayName("로그인하지 않고 비밀번호를 바꾸려 하면 401")
    void changePasswordWithoutLogin() throws Exception {
        mockMvc.perform(patch("/api/users/me/password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("oldpassword", "newpassword1234"))))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("현재 비밀번호가 틀리면 401")
    void changePasswordWrongCurrent() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        doThrow(new AuthenticationFailedException(ErrorCode.WRONG_PASSWORD, "현재 비밀번호가 올바르지 않습니다."))
                .when(userService).changePassword(any(), any());

        mockMvc.perform(patch("/api/users/me/password")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("wrongpassword", "newpassword1234"))))
                .andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("새 비밀번호가 8자 미만이면 400 — 가입 때와 같은 제한")
    void changePasswordTooShort() throws Exception {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        mockMvc.perform(patch("/api/users/me/password")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new ChangePasswordRequest("oldpassword", "short"))))
                .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("가입 비밀번호가 72바이트를 넘으면 400을 반환한다")
    void signUpRejectsPasswordOverByteLimit() throws Exception {
        // BCrypt 72바이트 상한. 글자 수 제한으로는 한글 25자를 막지 못함
        String password = "가".repeat(25);
        SignUpRequest request = new SignUpRequest("test@odolog.com", password, "닉네임", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value(org.hamcrest.Matchers.containsString("72바이트")));
    }

    @Test
    @DisplayName("가입 비밀번호가 정확히 72바이트면 통과한다")
    void signUpAcceptsPasswordAtByteLimit() throws Exception {
        // 경계값: 한글 24자는 통과
        User user = new User("test@odolog.com", "encoded", "닉네임");
        ReflectionTestUtils.setField(user, "id", 1L);
        when(userService.signUp(any())).thenReturn(user);

        String password = "가".repeat(24);
        SignUpRequest request = new SignUpRequest("test@odolog.com", password, "닉네임", null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated());
    }

    @Test
    @DisplayName("비밀번호 변경도 72바이트를 넘으면 400을 반환한다")
    void changePasswordRejectsPasswordOverByteLimit() throws Exception {
        // 변경에도 가입과 같은 제한
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(SessionConst.LOGIN_USER_ID, 1L);

        ChangePasswordRequest request = new ChangePasswordRequest("current1234", "a".repeat(73));

        mockMvc.perform(patch("/api/users/me/password")
                        .session(session)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest());
    }

    @Test
    @DisplayName("글자 방향을 뒤집는 문자·줄 구분자가 든 닉네임은 400 — ASCII 밖의 제어 문자도")
    void signUpRejectsUnicodeControlNickname() throws Exception {
        for (String nickname : new String[]{"ab\u202Ecd", "ab\u2028cd", "ab\u0085cd"}) {
            SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", nickname, null, null, null, null);

            mockMvc.perform(post("/api/users")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(request)))
                    .andExpect(status().isBadRequest());
        }
        verify(userService, never()).signUp(any());
    }

    @Test
    @DisplayName("합성 이모지 닉네임은 통과한다 — 가족(ZWJ)·잉글랜드 깃발(태그 문자)")
    void signUpAcceptsComposedEmojiNickname() throws Exception {
        User user = new User("test@odolog.com", "encoded", "닉네임");
        ReflectionTestUtils.setField(user, "id", 1L);
        when(userService.signUp(any())).thenReturn(user);

        String england = "\uD83C\uDFF4\uDB40\uDC67\uDB40\uDC62\uDB40\uDC65\uDB40\uDC6E\uDB40\uDC67\uDB40\uDC7F";
        for (String nickname : new String[]{"👨\u200D👩\u200D👧", england}) {
            SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", nickname, null, null, null, null);

            mockMvc.perform(post("/api/users")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(request)))
                    .andExpect(status().isCreated());
        }
    }

    @Test
    @DisplayName("아주 긴 닉네임도 500 이 아니라 400 — 정규식이 글자마다 재귀하면 스택이 넘침")
    void signUpRejectsHugeNicknameWithoutStackOverflow() throws Exception {
        SignUpRequest request = new SignUpRequest("test@odolog.com", "password1234", "x".repeat(200_000), null, null, null, null);

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest());
        verify(userService, never()).signUp(any());
    }

    @Test
    @DisplayName("짝 없는 서로게이트가 든 닉네임은 400 — 저장하면 '?' 로 바뀌어 응답과 다음 조회가 달라짐")
    void signUpRejectsLoneSurrogateNickname() throws Exception {
        // JSON 이스케이프로만 보낼 수 있음. 문자열을 UTF-8 로 바꾸는 순간 '?' 가 되므로 본문을 직접 적음
        String body = "{\"email\":\"test@odolog.com\",\"password\":\"password1234\",\"nickname\":\"\\uD800abc\"}";

        mockMvc.perform(post("/api/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isBadRequest());
        verify(userService, never()).signUp(any());
    }
}
