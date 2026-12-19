package com.odolog.app.reminder;

import com.odolog.app.maintenance.domain.ServiceType;
import com.odolog.app.renewal.domain.RenewalKind;
import com.odolog.app.summary.dto.response.HomeSummaryResponse.UpcomingRenewal;
import com.odolog.app.summary.dto.response.HomeSummaryResponse.UpcomingService;
import com.odolog.app.user.domain.Language;
import com.odolog.app.user.domain.UnitSystem;
import com.odolog.app.user.domain.User;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.mail.MailSendException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;

import java.time.LocalDate;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;

/** 알림 메일의 받는 사람·언어·단위·수신 거부 링크 */
class ReminderMailerTest {

    private final JavaMailSender mailSender = mock(JavaMailSender.class);
    private final ReminderMailer mailer = new ReminderMailer(mailSender, "http://localhost:5173", "");

    @Test
    @DisplayName("한국어: 정비는 남은 날·거리, 일정은 마감일과 함께, 끝에 수신 거부 링크(토큰 인코딩)")
    void composesKorean() {
        User user = user(Language.KO, UnitSystem.KM_PER_L, "a+b");

        SimpleMailMessage message = mailer.compose(user,
                List.of(new UpcomingService("V1", "현대 아반떼", ServiceType.ENGINE_OIL, true, false, -1200, -3,
                        null, null, null, null, null)),
                List.of(new UpcomingRenewal("V1", "현대 아반떼", "R1", RenewalKind.INSURANCE, null,
                        LocalDate.of(2027, 1, 5), 12, false, true, 15)));

        assertThat(message.getTo()).containsExactly("me@odolog.com");
        assertThat(message.getSubject()).isEqualTo("[오도로그] 이번 주 챙길 일 2건");
        assertThat(message.getText())
                .contains("- 현대 아반떼 · 엔진오일: 지남 (3일 지남, 1,200 km 지남)")
                .contains("- 현대 아반떼 · 보험 만기: 곧 (2027-01-05, 15일 남음)")
                .contains("http://localhost:5173/reminders/unsubscribe?token=a%2Bb");
    }

    @Test
    @DisplayName("영어·마일: 거리를 마일로 바꾸고 만든 종류는 그 이름으로")
    void composesEnglishInMiles() {
        User user = user(Language.EN, UnitSystem.MPG_US, "token");

        SimpleMailMessage message = mailer.compose(user,
                List.of(new UpcomingService("V1", "Kia Carnival", ServiceType.OTHER, false, true, 1000, null,
                        null, null, null, null, "Dashcam check")),
                List.of());

        assertThat(message.getSubject()).isEqualTo("[OdoLog] 1 to take care of this week");
        assertThat(message.getText()).contains("- Kia Carnival · Dashcam check: due soon (621 mi left)");
    }

    @Test
    @DisplayName("발송이 실패해도 예외를 밖으로 내지 않는다 — 다른 사용자의 확인을 막지 않게")
    void swallowsSendFailure() {
        doThrow(new MailSendException("down")).when(mailSender).send(any(SimpleMailMessage.class));

        assertThatCode(() -> mailer.send(user(Language.JA, UnitSystem.KM_PER_L, "t"), List.of(), List.of()))
                .doesNotThrowAnyException();
    }

    private static User user(Language language, UnitSystem unitSystem, String token) {
        User user = new User("me@odolog.com", "hash", "나");
        user.changeLanguage(language);
        user.changeUnitSystem(unitSystem);
        user.turnOnReminderEmail(token);
        return user;
    }
}
