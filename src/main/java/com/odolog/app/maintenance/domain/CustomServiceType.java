package com.odolog.app.maintenance.domain;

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

/**
 * 사용자가 만든 정비 종류. 이름 + 권장 주기(km·개월 중 하나 이상)
 * 사용자 단위: 같은 종류를 여러 차에 씀. 차량별 주기 덮어쓰기는 없음(주기를 고치면 모든 차에)
 * 기록은 type OTHER + 이 종류를 가리킴
 */
@Entity
@Table(
        name = "custom_service_types",
        uniqueConstraints = {
                @UniqueConstraint(name = "uk_custom_service_types_public_id", columnNames = "public_id"),
                // 같은 이름 판정은 DB 정렬 규칙(대소문자·전각)
                @UniqueConstraint(name = "uk_custom_service_types_user_name", columnNames = {"user_id", "name"})
        })
public class CustomServiceType extends BaseTimeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** URL·API 용 공개 id(규칙 9-1) */
    @Column(name = "public_id", nullable = false, updatable = false, length = PublicId.LENGTH,
            columnDefinition = PublicId.COLUMN_DEFINITION)
    private String publicId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(
            name = "user_id",
            nullable = false,
            foreignKey = @ForeignKey(name = "fk_custom_service_types_user"))
    private User owner;

    @Column(nullable = false, length = 50)
    private String name;

    @Column(name = "interval_km")
    private Integer intervalKm;

    @Column(name = "interval_months")
    private Integer intervalMonths;

    protected CustomServiceType() {
    }

    public CustomServiceType(User owner, String name, Integer intervalKm, Integer intervalMonths) {
        this.publicId = PublicId.generate();
        this.owner = owner;
        this.name = name;
        this.intervalKm = intervalKm;
        this.intervalMonths = intervalMonths;
    }

    public void change(String name, Integer intervalKm, Integer intervalMonths) {
        this.name = name;
        this.intervalKm = intervalKm;
        this.intervalMonths = intervalMonths;
    }

    public Long getId() {
        return id;
    }

    public String getPublicId() {
        return publicId;
    }

    public User getOwner() {
        return owner;
    }

    public String getName() {
        return name;
    }

    public Integer getIntervalKm() {
        return intervalKm;
    }

    public Integer getIntervalMonths() {
        return intervalMonths;
    }
}
