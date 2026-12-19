package com.odolog.app.user.domain;

import com.odolog.app.common.domain.BaseTimeEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.ForeignKey;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

import java.time.LocalDateTime;

/** 이메일 주소 변경 토큰. 새 주소로 보낸 링크의 해시. 쓰면 행을 지움 */
@Entity
@Table(
        name = "email_change_tokens",
        uniqueConstraints = @UniqueConstraint(
                name = "uk_email_change_tokens_token_hash",
                columnNames = "token_hash"),
        // 만료 토큰 정리 DELETE 용
        indexes = @Index(name = "idx_email_change_tokens_expires_at", columnList = "expires_at"))
public class EmailChangeToken extends BaseTimeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "user_id",
            nullable = false,
            foreignKey = @ForeignKey(name = "fk_email_change_tokens_user"))
    private User user;

    /** users.email 과 같은 길이 */
    @Column(name = "new_email", nullable = false, length = 100)
    private String newEmail;

    /** SHA-256 16진수 */
    @Column(name = "token_hash", nullable = false, length = 64)
    private String tokenHash;

    @Column(name = "expires_at", nullable = false)
    private LocalDateTime expiresAt;

    protected EmailChangeToken() {
    }

    public EmailChangeToken(User user, String newEmail, String tokenHash, LocalDateTime expiresAt) {
        this.user = user;
        this.newEmail = newEmail;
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

    public User getUser() {
        return user;
    }

    public String getNewEmail() {
        return newEmail;
    }

    public String getTokenHash() {
        return tokenHash;
    }

    public LocalDateTime getExpiresAt() {
        return expiresAt;
    }
}
