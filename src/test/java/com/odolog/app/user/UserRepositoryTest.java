package com.odolog.app.user;

import com.odolog.app.common.config.JpaAuditingConfig;
import com.odolog.app.user.domain.User;
import org.hibernate.exception.ConstraintViolationException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;

import java.util.Optional;

import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@DataJpaTest
// @DataJpaTest 는 Auditing 설정 미포함. 없으면 created_at NOT NULL 위반
@Import(JpaAuditingConfig.class)
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class UserRepositoryTest {

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private TestEntityManager em;

    @Test
    @DisplayName("사용자를 저장하면 id와 createdAt이 채워진다")
    void save() {
        User user = new User("a@odolog.com", "encoded-pw", "차주A");

        User saved = userRepository.save(user);

        assertThat(saved.getId()).isNotNull();
        assertThat(saved.getCreatedAt()).isNotNull();
        assertThat(saved.getUpdatedAt()).isEqualTo(saved.getCreatedAt());
    }

    @Test
    @DisplayName("findByEmail 은 이메일로 사용자를 찾고, 없으면 빈 Optional 을 준다")
    void findByEmail() {
        em.persist(new User("b@odolog.com", "encoded-pw", "차주B"));
        em.flush();
        em.clear();

        Optional<User> found = userRepository.findByEmail("b@odolog.com");
        Optional<User> notFound = userRepository.findByEmail("none@odolog.com");

        assertThat(found).isPresent();
        assertThat(found.get().getNickname()).isEqualTo("차주B");
        assertThat(notFound).isEmpty();
    }

    @Test
    @DisplayName("existsByEmail 은 가입 여부만 boolean 으로 알려준다")
    void existsByEmail() {
        em.persist(new User("c@odolog.com", "encoded-pw", "차주C"));
        em.flush();

        assertThat(userRepository.existsByEmail("c@odolog.com")).isTrue();
        assertThat(userRepository.existsByEmail("none@odolog.com")).isFalse();
    }

    @Test
    @DisplayName("같은 이메일을 두 번 저장하면 유니크 제약이 막는다")
    void duplicateEmailHitsUniqueConstraint() {
        userRepository.saveAndFlush(new User("dup@odolog.com", "encoded-pw", "차주A"));

        // 핸들러가 기대는 예외 모양(ConstraintViolationException, UNIQUE) 고정
        assertThatThrownBy(() -> userRepository.saveAndFlush(
                new User("dup@odolog.com", "encoded-pw", "차주B")))
                .isInstanceOf(DataIntegrityViolationException.class)
                .cause()
                .isInstanceOf(ConstraintViolationException.class)
                .satisfies(cause -> {
                    ConstraintViolationException violation = (ConstraintViolationException) cause;
                    assertThat(violation.getKind()).isEqualTo(ConstraintViolationException.ConstraintKind.UNIQUE);
                    // 핸들러가 이 이름으로 EMAIL_DUPLICATE 를 고름(규칙 6 의 이름 붙이기 덕)
                    assertThat(violation.getConstraintName()).isEqualTo("uk_users_email");
                });
    }

    @Test
    @DisplayName("알림 차지는 그날 한 번만 1 을 주고, 끈 사용자는 차지하지 못한다")
    void claimReminderOncePerDay() {
        User on = new User("on@odolog.com", "encoded-pw", "켬");
        on.turnOnReminderEmail("token-on");
        User off = new User("off@odolog.com", "encoded-pw", "끔");
        em.persist(on);
        em.persist(off);
        em.flush();
        em.clear();
        LocalDate monday = LocalDate.of(2026, 12, 21);

        assertThat(userRepository.findReminderRecipientIds()).containsExactly(on.getId());
        assertThat(userRepository.claimReminder(on.getId(), monday)).isEqualTo(1);
        assertThat(userRepository.claimReminder(on.getId(), monday)).isZero();
        assertThat(userRepository.claimReminder(off.getId(), monday)).isZero();
        // 다음 주에는 다시
        assertThat(userRepository.claimReminder(on.getId(), monday.plusWeeks(1))).isEqualTo(1);
        assertThat(userRepository.findByReminderToken("token-on")).map(User::getId).contains(on.getId());
    }
}
