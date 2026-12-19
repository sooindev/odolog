package com.odolog.app.reminder.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 수신 거부 링크의 토큰. URL 이 아니라 본문으로(주소는 로그에 남음) */
public record ReminderUnsubscribeRequest(

        @NotBlank
        @Size(max = 100)
        String token
) {
}
