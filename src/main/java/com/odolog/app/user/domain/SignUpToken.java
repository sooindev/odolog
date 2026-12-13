package com.odolog.app.user.domain;

import com.odolog.app.common.domain.BaseTimeEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.LocalDateTime;

/** 가입 확인 토큰. 계정이 생기기 전이라 사용자 대신 주소에 묶음. 원본 대신 해시 저장 */
@Entity
@Table(
        name = "signup_tokens",
        uniqueConstraints = @UniqueConstraint(
                name = "uk_signup_tokens_token_hash",
                columnNames = "token_hash"),
        indexes = {
                // 재발급 때 같은 주소의 옛 토큰 삭제용
                @Index(name = "idx_signup_tokens_email", columnList = "email"),
                // 만료 토큰 정리 DELETE 용
                @Index(name = "idx_signup_tokens_expires_at", columnList = "expires_at")
        })
public class SignUpToken extends BaseTimeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** users.email 과 같은 길이 */
    @Column(nullable = false, length = 100)
    private String email;

    /** SHA-256 16진수 */
    @Column(name = "token_hash", nullable = false, length = 64)
    private String tokenHash;

    @Column(name = "expires_at", nullable = false)
    private LocalDateTime expiresAt;

    protected SignUpToken() {
    }

    public SignUpToken(String email, String tokenHash, LocalDateTime expiresAt) {
        this.email = email;
        this.tokenHash = tokenHash;
        this.expiresAt = expiresAt;
    }

    /** 쓰면 행을 지우므로 만료만 봄 */
    public boolean isUsable(LocalDateTime now) {
        return now.isBefore(expiresAt);
    }

    public Long getId() {
        return id;
    }

    public String getEmail() {
        return email;
    }

    public String getTokenHash() {
        return tokenHash;
    }

    public LocalDateTime getExpiresAt() {
        return expiresAt;
    }
}
