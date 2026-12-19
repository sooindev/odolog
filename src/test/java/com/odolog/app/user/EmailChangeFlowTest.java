package com.odolog.app.user;

import com.odolog.app.common.exception.type.AuthenticationFailedException;
import com.odolog.app.user.domain.PasswordResetToken;
import com.odolog.app.user.domain.User;
import com.odolog.app.user.dto.request.ChangePasswordRequest;
import com.odolog.app.user.dto.request.EmailChangeRequest;
import com.odolog.app.user.dto.request.PasswordResetConfirmRequest;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doAnswer;

/**
 * 주소 변경을 실제 DB 로. 발급은 다른 스레드라 issue 를 직접 트랜잭션 안에서 부름
 * 이 클래스에 @Transactional 금지. 서비스 설정이 무시됨
 */
@SpringBootTest
class EmailChangeFlowTest {

    @Autowired
    private EmailChangeService emailChangeService;

    @Autowired
    private UserService userService;

    @Autowired
    private PasswordResetService passwordResetService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private EmailChangeTokenRepository tokenRepository;

    @Autowired
    private PasswordResetTokenRepository passwordResetTokenRepository;

    @Autowired
    private PlatformTransactionManager transactionManager;

    // UserServiceTransactionTest 와 같은 덮어쓰기라 스프링 컨텍스트를 같이 씀
    @MockitoSpyBean
    private PasswordEncoder passwordEncoder;

    private User user;

    @BeforeEach
    void setUp() {
        user = userRepository.save(new User("old@odolog.com", passwordEncoder.encode("password1234"), "나"));
    }

    @AfterEach
    void tearDown() {
        tokenRepository.deleteAll();
        passwordResetTokenRepository.deleteAll();
        userRepository.deleteAll();
    }

    @Test
    @DisplayName("발급한 링크로 확정하면 주소가 바뀌고 그 사용자의 변경·재설정 토큰이 남지 않는다")
    void changesEmail() {
        String token = issue("new@odolog.com");
        passwordResetTokenRepository.save(new PasswordResetToken(user, "c".repeat(64), LocalDateTime.now().plusMinutes(30)));

        emailChangeService.confirm(token);

        assertThat(userRepository.findById(user.getId()).orElseThrow().getEmail()).isEqualTo("new@odolog.com");
        assertThat(tokenRepository.count()).isZero();
        assertThat(passwordResetTokenRepository.count()).isZero();
        // 같은 링크를 다시 열면 401
        assertThatThrownBy(() -> emailChangeService.confirm(token)).isInstanceOf(AuthenticationFailedException.class);
    }

    @Test
    @DisplayName("다시 요청하면 앞 링크는 못 쓴다 — 사용자당 링크 하나")
    void reissueInvalidatesEarlierLink() {
        String first = issue("first@odolog.com");
        String second = issue("second@odolog.com");

        assertThatThrownBy(() -> emailChangeService.confirm(first)).isInstanceOf(AuthenticationFailedException.class);
        emailChangeService.confirm(second);
        assertThat(userRepository.findById(user.getId()).orElseThrow().getEmail()).isEqualTo("second@odolog.com");
    }

    @Test
    @DisplayName("비밀번호를 바꾸면 진행 중인 주소 변경이 취소된다")
    void passwordChangeCancelsPendingChange() {
        String token = issue("new@odolog.com");

        userService.changePassword(user.getId(), new ChangePasswordRequest("password1234", "newpassword1234"));

        assertThatThrownBy(() -> emailChangeService.confirm(token)).isInstanceOf(AuthenticationFailedException.class);
        assertThat(userRepository.findById(user.getId()).orElseThrow().getEmail()).isEqualTo("old@odolog.com");
    }

    @Test
    @DisplayName("비밀번호를 재설정하면 진행 중인 주소 변경이 취소된다 — 요청 알림 메일이 권하는 길")
    void passwordResetCancelsPendingChange() {
        String token = issue("new@odolog.com");
        passwordResetTokenRepository.save(new PasswordResetToken(user, LinkToken.hash("reset-token"),
                LocalDateTime.now().plusMinutes(30)));

        passwordResetService.confirm(new PasswordResetConfirmRequest("reset-token", "newpassword1234"));

        assertThatThrownBy(() -> emailChangeService.confirm(token)).isInstanceOf(AuthenticationFailedException.class);
    }

    @Test
    @DisplayName("요청의 비밀번호 확인(BCrypt)은 트랜잭션 밖이다")
    void requestVerifiesPasswordOutsideTransaction() {
        // 남의 주소로 요청. 다른 스레드의 발급이 토큰을 만들지 않아 정리와 엇갈리지 않게
        userRepository.save(new User("taken@odolog.com", "x", "남"));
        List<Boolean> inTransaction = new ArrayList<>();
        doAnswer(invocation -> {
            inTransaction.add(TransactionSynchronizationManager.isActualTransactionActive());
            return invocation.callRealMethod();
        }).when(passwordEncoder).matches(any(), any());

        emailChangeService.request(user.getId(), new EmailChangeRequest("taken@odolog.com", "password1234"));

        assertThat(inTransaction).containsExactly(false);
    }

    /** 다른 스레드가 할 발급을 직접. 메일 대신 원본 토큰을 되찾으려고 해시와 대조 */
    private String issue(String newEmail) {
        String hash = userRepository.findById(user.getId()).orElseThrow().getPassword();
        new TransactionTemplate(transactionManager)
                .executeWithoutResult(status -> emailChangeService.issue(user.getId(), hash, newEmail));
        // 원본은 메일로만 나가므로 저장된 행을 새 토큰으로 바꿔 씀
        String raw = LinkToken.generate();
        new TransactionTemplate(transactionManager).executeWithoutResult(status ->
                tokenRepository.findAll().forEach(token ->
                        ReflectionTestUtils.setField(token, "tokenHash", LinkToken.hash(raw))));
        return raw;
    }
}
