package com.odolog.app.user;

import com.odolog.app.common.config.JpaAuditingConfig;
import com.odolog.app.user.domain.SignUpToken;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.boot.jpa.test.autoconfigure.TestEntityManager;
import org.springframework.context.annotation.Import;

import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@Import(JpaAuditingConfig.class)
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class SignUpTokenRepositoryTest {

    @Autowired
    private SignUpTokenRepository repository;

    @Autowired
    private TestEntityManager entityManager;

    @Test
    @DisplayName("만료 전 토큰만 주소를 돌려준다")
    void findsUsableEmailOnlyBeforeExpiry() {
        LocalDateTime now = LocalDateTime.now();
        repository.save(new SignUpToken("live@odolog.com", "live", now.plusHours(1)));
        repository.save(new SignUpToken("dead@odolog.com", "dead", now.minusSeconds(1)));
        entityManager.flush();

        assertThat(repository.findUsableEmail("live", now)).contains("live@odolog.com");
        assertThat(repository.findUsableEmail("dead", now)).isEmpty();
        assertThat(repository.findUsableEmail("none", now)).isEmpty();
    }

    @Test
    @DisplayName("주소로 지우면 그 주소의 토큰만 전부 사라진다")
    void deletesByEmail() {
        LocalDateTime later = LocalDateTime.now().plusHours(1);
        repository.save(new SignUpToken("a@odolog.com", "a1", later));
        repository.save(new SignUpToken("a@odolog.com", "a2", later));
        repository.save(new SignUpToken("b@odolog.com", "b1", later));
        entityManager.flush();

        assertThat(repository.deleteByEmail("a@odolog.com")).isEqualTo(2);
        entityManager.clear();

        assertThat(repository.findAll()).extracting(SignUpToken::getEmail).containsExactly("b@odolog.com");
    }

    @Test
    @DisplayName("만료 정리는 지난 토큰만 지운다")
    void deletesExpired() {
        LocalDateTime now = LocalDateTime.now();
        repository.save(new SignUpToken("live@odolog.com", "live", now.plusHours(1)));
        repository.save(new SignUpToken("dead@odolog.com", "dead", now.minusMinutes(1)));
        entityManager.flush();

        assertThat(repository.deleteByExpiresAtBefore(now)).isEqualTo(1);
        entityManager.clear();

        assertThat(repository.findAll()).extracting(SignUpToken::getEmail).containsExactly("live@odolog.com");
    }
}
