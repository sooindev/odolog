package com.odolog.app.user;

import com.odolog.app.user.domain.SignUpToken;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.Optional;

public interface SignUpTokenRepository extends JpaRepository<SignUpToken, Long> {

    /** 행 잠금. 같은 링크를 두 번 눌러도 계정은 하나 */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<SignUpToken> findByTokenHash(String tokenHash);

    /** 아직 쓸 수 있는 토큰의 주소. 잠금 없이. 쓸 수 없는 링크는 BCrypt 전에 거름 */
    @Query("select t.email from SignUpToken t where t.tokenHash = :tokenHash and t.expiresAt > :now")
    Optional<String> findUsableEmail(@Param("tokenHash") String tokenHash, @Param("now") LocalDateTime now);

    /** 재발급·가입 완료 때 그 주소의 토큰 전부 삭제. DELETE 한 문장(동시 요청이 같은 행을 지울 때 충돌 방지) */
    @Modifying
    @Query("delete from SignUpToken t where t.email = :email")
    int deleteByEmail(@Param("email") String email);

    /** 만료 토큰 정리. 위와 같은 이유로 한 문장 */
    @Modifying
    @Query("delete from SignUpToken t where t.expiresAt < :cutoff")
    int deleteByExpiresAtBefore(@Param("cutoff") LocalDateTime cutoff);
}
