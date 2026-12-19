package com.odolog.app.user;

import com.odolog.app.common.auth.LoginSessionRegistry;
import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.user.dto.request.EmailChangeConfirmRequest;
import com.odolog.app.user.dto.request.EmailChangeRequest;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 이메일 주소 변경 둘. 새 주소로 링크 요청 → 링크에서 확정 */
@RestController
@RequestMapping("/api/users")
public class EmailChangeController {

    private final EmailChangeService emailChangeService;
    private final LoginSessionRegistry sessionRegistry;

    public EmailChangeController(EmailChangeService emailChangeService, LoginSessionRegistry sessionRegistry) {
        this.emailChangeService = emailChangeService;
        this.sessionRegistry = sessionRegistry;
    }

    /** 새 주소가 가입돼 있든 아니든 204 */
    @PostMapping("/me/email-change")
    public ResponseEntity<Void> request(@Valid @RequestBody EmailChangeRequest request, @LoginUser Long userId) {
        emailChangeService.request(userId, request);
        return ResponseEntity.noContent().build();
    }

    /** 바뀐 뒤 그 사용자의 다른 세션 종료. 지금 세션이 그 사용자의 것이면 남김 */
    @PostMapping("/email-change/confirm")
    public ResponseEntity<Void> confirm(@Valid @RequestBody EmailChangeConfirmRequest request,
                                        HttpServletRequest httpRequest) {
        Long userId = emailChangeService.confirm(request.token());
        sessionRegistry.invalidateOthers(userId, httpRequest.getSession(false));
        return ResponseEntity.noContent().build();
    }
}
