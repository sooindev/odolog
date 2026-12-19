package com.odolog.app.user;

import com.odolog.app.user.domain.User;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface UserRepository extends JpaRepository<User, Long> {

    Optional<User> findByEmail(String email);

    /** 정비 알림을 켠 사용자. 매시 확인 */
    @Query("select u.id from User u where u.reminderEmail = true order by u.id")
    List<Long> findReminderRecipientIds();

    /** 이번 확인을 차지. 1 이면 이 실행이 보냄. 여러 대가 떠도 한 번만 */
    @Transactional
    @Modifying
    @Query("update User u set u.reminderSentOn = :today where u.id = :id and u.reminderEmail = true"
            + " and (u.reminderSentOn is null or u.reminderSentOn < :today)")
    int claimReminder(@Param("id") Long id, @Param("today") LocalDate today);

    Optional<User> findByReminderToken(String reminderToken);

    boolean existsByEmail(String email);

    /** 행 잠금 조회. 한 사용자의 계정 단위 쓰기(비밀번호 변경·탈퇴·재설정 확정·가져오기)를 한 줄로 세움 */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<User> findLockedById(Long id);

    /** 행 잠금 조회. 같은 주소의 재설정 발급을 한 줄로 세움(토큰 삭제·저장끼리 충돌 방지) */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<User> findLockedByEmail(String email);
}
