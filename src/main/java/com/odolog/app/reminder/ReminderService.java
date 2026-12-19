package com.odolog.app.reminder;

import com.odolog.app.summary.HomeSummaryService;
import com.odolog.app.summary.dto.response.HomeSummaryResponse;
import com.odolog.app.summary.dto.response.HomeSummaryResponse.UpcomingRenewal;
import com.odolog.app.summary.dto.response.HomeSummaryResponse.UpcomingService;
import com.odolog.app.user.UserRepository;
import com.odolog.app.user.domain.User;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.List;

/**
 * 주 1회 정비 알림. 사용자 시간대의 월요일 9시 이후 첫 확인에서 한 번
 * 판정은 홈 요약과 같은 계산(지남·곧)을 그대로 씀. 챙길 것이 없으면 보내지 않음
 */
@Service
@Transactional(readOnly = true)
public class ReminderService {

    private static final Logger log = LoggerFactory.getLogger(ReminderService.class);

    static final DayOfWeek SEND_DAY = DayOfWeek.MONDAY;
    static final int SEND_HOUR = 9;

    private final UserRepository userRepository;
    private final HomeSummaryService homeSummaryService;
    private final ReminderMailer mailer;

    public ReminderService(UserRepository userRepository, HomeSummaryService homeSummaryService, ReminderMailer mailer) {
        this.userRepository = userRepository;
        this.homeSummaryService = homeSummaryService;
        this.mailer = mailer;
    }

    /**
     * 켠 사용자마다 확인. 한 사람의 실패가 다른 사람을 막지 않게 따로
     * 트랜잭션 없이. 사용자마다 읽기·차지가 각자 짧은 트랜잭션
     */
    @Transactional(propagation = Propagation.NOT_SUPPORTED)
    public int sendDue(Instant now) {
        int sent = 0;
        for (Long userId : userRepository.findReminderRecipientIds()) {
            try {
                if (sendIfDue(userId, now)) {
                    sent++;
                }
            } catch (RuntimeException e) {
                log.error("정비 알림 확인 실패: 사용자 {}", userId, e);
            }
        }
        return sent;
    }

    private boolean sendIfDue(Long userId, Instant now) {
        User user = userRepository.findById(userId).orElse(null);
        if (user == null || !user.isReminderEmail()) {
            return false;
        }
        ZonedDateTime local = now.atZone(ZoneId.of(user.getTimeZone()));
        if (local.getDayOfWeek() != SEND_DAY || local.getHour() < SEND_HOUR) {
            return false;
        }
        LocalDate today = local.toLocalDate();
        // 차지한 실행만 계속. 그 사이 끈 사용자도 여기서 걸러짐
        if (userRepository.claimReminder(userId, today) == 0) {
            return false;
        }

        HomeSummaryResponse summary = homeSummaryService.summarize(userId, today, user.getCurrency());
        List<UpcomingService> services = summary.upcoming().stream()
                .filter(service -> service.overdue() || service.dueSoon())
                .toList();
        List<UpcomingRenewal> renewals = summary.renewals().stream()
                .filter(renewal -> renewal.overdue() || renewal.dueSoon())
                .toList();
        if (services.isEmpty() && renewals.isEmpty()) {
            return false;
        }

        mailer.send(user, services, renewals);
        return true;
    }

    /** 메일의 수신 거부 링크. 없는 토큰도 같은 응답(링크가 무엇을 가리키는지 말하지 않음) */
    @Transactional
    public void unsubscribe(String token) {
        userRepository.findByReminderToken(token).ifPresent(User::turnOffReminderEmail);
    }
}
