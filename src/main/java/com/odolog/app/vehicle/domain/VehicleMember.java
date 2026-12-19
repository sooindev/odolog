package com.odolog.app.vehicle.domain;

import com.odolog.app.common.domain.BaseTimeEntity;
import com.odolog.app.common.domain.PublicId;
import com.odolog.app.user.domain.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.ForeignKey;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import org.hibernate.annotations.OnDelete;
import org.hibernate.annotations.OnDeleteAction;

/**
 * 공유받은 사람. 기록을 읽고 적지만 차량 정보·주기·삭제·공유는 주인만
 * 차량이나 사용자가 지워지면 DB 가 함께 지움(ON DELETE CASCADE)
 */
@Entity
@Table(
        name = "vehicle_members",
        uniqueConstraints = {
                @UniqueConstraint(name = "uk_vehicle_members_public_id", columnNames = "public_id"),
                @UniqueConstraint(name = "uk_vehicle_members_vehicle_user", columnNames = {"vehicle_id", "user_id"})
        })
public class VehicleMember extends BaseTimeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** URL·API 용 공개 id(규칙 9-1) */
    @Column(name = "public_id", nullable = false, updatable = false, length = PublicId.LENGTH,
            columnDefinition = PublicId.COLUMN_DEFINITION)
    private String publicId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    @JoinColumn(name = "vehicle_id", nullable = false, foreignKey = @ForeignKey(name = "fk_vehicle_members_vehicle"))
    private Vehicle vehicle;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @OnDelete(action = OnDeleteAction.CASCADE)
    @JoinColumn(name = "user_id", nullable = false, foreignKey = @ForeignKey(name = "fk_vehicle_members_user"))
    private User user;

    protected VehicleMember() {
    }

    public VehicleMember(Vehicle vehicle, User user) {
        this.publicId = PublicId.generate();
        this.vehicle = vehicle;
        this.user = user;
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

    public User getUser() {
        return user;
    }
}
