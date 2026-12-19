package com.odolog.app.share.domain;

import com.odolog.app.common.domain.BaseTimeEntity;
import com.odolog.app.common.domain.PublicId;
import com.odolog.app.vehicle.domain.Vehicle;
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
import org.hibernate.annotations.OnDelete;
import org.hibernate.annotations.OnDeleteAction;

import java.time.LocalDateTime;

/**
 * 차량 공유 초대. 받는 주소로 보낸 링크의 해시. 수락하면 행을 지움
 * 같은 차·같은 주소는 하나(다시 보내면 앞 링크를 지움). 차가 지워지면 DB 가 함께 지움
 */
@Entity
@Table(
        name = "vehicle_invitations",
        uniqueConstraints = {
                @UniqueConstraint(name = "uk_vehicle_invitations_public_id", columnNames = "public_id"),
                @UniqueConstraint(name = "uk_vehicle_invitations_token_hash", columnNames = "token_hash"),
                @UniqueConstraint(name = "uk_vehicle_invitations_vehicle_email", columnNames = {"vehicle_id", "email"})
        },
        indexes = @Index(name = "idx_vehicle_invitations_expires_at", columnList = "expires_at"))
public class VehicleInvitation extends BaseTimeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** URL·API 용 공개 id(규칙 9-1) */
    @Column(name = "public_id", nullable = false, updatable = false, length = PublicId.LENGTH,
            columnDefinition = PublicId.COLUMN_DEFINITION)
    private String publicId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    @JoinColumn(name = "vehicle_id", nullable = false, foreignKey = @ForeignKey(name = "fk_vehicle_invitations_vehicle"))
    private Vehicle vehicle;

    /** 받는 주소. 주인이 적은 그대로(가입 여부와 무관) */
    @Column(nullable = false, length = 100)
    private String email;

    /** SHA-256 16진수 */
    @Column(name = "token_hash", nullable = false, length = 64)
    private String tokenHash;

    @Column(name = "expires_at", nullable = false)
    private LocalDateTime expiresAt;

    protected VehicleInvitation() {
    }

    public VehicleInvitation(Vehicle vehicle, String email, String tokenHash, LocalDateTime expiresAt) {
        this.publicId = PublicId.generate();
        this.vehicle = vehicle;
        this.email = email;
        this.tokenHash = tokenHash;
        this.expiresAt = expiresAt;
    }

    /** 수락하면 행을 지우므로 만료만 봄 */
    public boolean isUsable(LocalDateTime now) {
        return now.isBefore(expiresAt);
    }

    public Long getId() {
        return id;
    }

    public String getPublicId() {
        return publicId;
    }

    public Vehicle getVehicle() {
        return vehicle;
    }

    public String getEmail() {
        return email;
    }

    public LocalDateTime getExpiresAt() {
        return expiresAt;
    }
}
