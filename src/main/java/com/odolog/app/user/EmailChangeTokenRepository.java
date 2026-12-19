package com.odolog.app.user;

import com.odolog.app.user.domain.EmailChangeToken;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.Optional;

public interface EmailChangeTokenRepository extends JpaRepository<EmailChangeToken, Long> {

    /** 행 잠금. 같은 링크를 두 번 눌러도 한 번만 바뀜 */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<EmailChangeToken> findByTokenHash(String tokenHash);

    /** 아직 쓸 수 있는 토큰의 주인. 잠금 없이. 확정이 사용자 행을 먼저 잠그려고 씀 */
    @Query("select t.user.id from EmailChangeToken t where t.tokenHash = :tokenHash and t.expiresAt > :now")
    Optional<Long> findUsableOwnerId(@Param("tokenHash") String tokenHash, @Param("now") LocalDateTime now);

    /** 재발급·확정·비밀번호 변경·재설정·탈퇴 때 그 사용자의 토큰 전부. DELETE 한 문장 */
    @Modifying
    @Query("delete from EmailChangeToken t where t.user.id = :userId")
    int deleteByUserId(@Param("userId") Long userId);

    /** 만료 토큰 정리. 위와 같은 이유로 한 문장 */
    @Modifying
    @Query("delete from EmailChangeToken t where t.expiresAt < :cutoff")
    int deleteByExpiresAtBefore(@Param("cutoff") LocalDateTime cutoff);
}
