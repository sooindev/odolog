package com.odolog.app.reminder;

import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;

import java.time.Instant;

/**
 * 매시 5분에 알림 확인. 메일 로그인 이름(MAIL_USERNAME)이 없으면 이 설정째 뜨지 않음
 * 시간대마다 월요일 9시가 다르므로 매시 돌고, 보낼지는 ReminderService 가 사용자마다 정함
 */
@Configuration
@EnableScheduling
@ConditionalOnExpression("'${spring.mail.username:}' != '' && ${odolog.reminder.enabled:true}")
public class ReminderScheduler {

    private final ReminderService reminderService;

    public ReminderScheduler(ReminderService reminderService) {
        this.reminderService = reminderService;
    }

    @Scheduled(cron = "0 5 * * * *")
    public void run() {
        reminderService.sendDue(Instant.now());
    }
}
