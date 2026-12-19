package com.odolog.app.reminder;

import com.odolog.app.reminder.dto.request.ReminderUnsubscribeRequest;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/** 알림 메일의 수신 거부. 로그인 불필요(메일 앱에서 열림). 켜기는 PATCH /api/users/me */
@Tag(name = "reminders")
@RestController
public class ReminderController {

    private final ReminderService reminderService;

    public ReminderController(ReminderService reminderService) {
        this.reminderService = reminderService;
    }

    /** 없는 토큰도 204 */
    @PostMapping("/api/reminders/unsubscribe")
    public ResponseEntity<Void> unsubscribe(@Valid @RequestBody ReminderUnsubscribeRequest request) {
        reminderService.unsubscribe(request.token());
        return ResponseEntity.noContent().build();
    }
}
