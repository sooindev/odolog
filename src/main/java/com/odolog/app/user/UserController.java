package com.odolog.app.user;

import com.odolog.app.common.auth.LoginSessionRegistry;
import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.user.domain.User;
import com.odolog.app.user.dto.request.ChangePasswordRequest;
import com.odolog.app.user.dto.request.LoginRequest;
import com.odolog.app.user.dto.request.UpdateProfileRequest;
import com.odolog.app.user.dto.response.UserResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final UserService userService;
    private final LoginService loginService;
    private final LoginSessionRegistry sessionRegistry;

    public UserController(UserService userService, LoginService loginService,
                          LoginSessionRegistry sessionRegistry) {
        this.userService = userService;
        this.loginService = loginService;
        this.sessionRegistry = sessionRegistry;
    }

    @PostMapping("/login")
    public ResponseEntity<UserResponse> login(@Valid @RequestBody LoginRequest request, HttpServletRequest httpRequest) {
        User user = loginService.login(request, httpRequest);
        return ResponseEntity.ok(UserResponse.from(user));
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(HttpServletRequest httpRequest) {
        HttpSession session = httpRequest.getSession(false);
        if (session != null) {
            session.invalidate();
        }

        return ResponseEntity.noContent().build();
    }

    @GetMapping("/me")
    public ResponseEntity<UserResponse> me(@LoginUser Long userId) {
        User user = userService.findById(userId);
        return ResponseEntity.ok(UserResponse.from(user));
    }

    // 204. 현재 세션 유지, 다른 기기 세션 종료
    @PatchMapping("/me/password")
    public ResponseEntity<Void> changePassword(@Valid @RequestBody ChangePasswordRequest request,
                                                 @LoginUser Long userId,
                                                 HttpServletRequest httpRequest) {
        userService.changePassword(userId, request);
        sessionRegistry.invalidateOthers(userId, httpRequest.getSession(false));
        return ResponseEntity.noContent().build();
    }

    @PatchMapping("/me")
    public ResponseEntity<UserResponse> updateMe(@LoginUser Long userId,
                                                  @Valid @RequestBody UpdateProfileRequest request) {
        User user = userService.updateProfile(userId, request);
        return ResponseEntity.ok(UserResponse.from(user));
    }
}
