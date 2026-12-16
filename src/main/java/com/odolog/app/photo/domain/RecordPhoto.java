package com.odolog.app.photo.domain;

import com.odolog.app.common.domain.BaseTimeEntity;
import com.odolog.app.common.domain.PublicId;
import com.odolog.app.expense.domain.Expense;
import com.odolog.app.fuel.domain.FuelRecord;
import com.odolog.app.maintenance.domain.MaintenanceRecord;
import com.odolog.app.vehicle.domain.Vehicle;
import jakarta.persistence.CheckConstraint;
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
 * 기록 하나에 붙은 영수증 사진(JPEG). 세 기록 칸 중 정확히 하나만 참
 * 기록이 지워지면 DB 가 함께 지움(ON DELETE CASCADE). 기록 쪽 기능이 사진을 몰라도 되게
 */
@Entity
@Table(
        name = "record_photos",
        uniqueConstraints = @UniqueConstraint(name = "uk_record_photos_public_id", columnNames = "public_id"),
        check = @CheckConstraint(name = "ck_record_photos_one_record", constraint =
                "(maintenance_record_id IS NOT NULL) + (fuel_record_id IS NOT NULL) + (expense_id IS NOT NULL) = 1"))
public class RecordPhoto extends BaseTimeEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** URL·API 용 공개 id(규칙 9-1) */
    @Column(name = "public_id", nullable = false, updatable = false, length = PublicId.LENGTH,
            columnDefinition = PublicId.COLUMN_DEFINITION)
    private String publicId;

    /** 소유 확인·차량별 목록용. 기록의 차량과 같은 값 */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "vehicle_id", nullable = false, foreignKey = @ForeignKey(name = "fk_record_photos_vehicle"))
    private Vehicle vehicle;

    @ManyToOne(fetch = FetchType.LAZY)
    @OnDelete(action = OnDeleteAction.CASCADE)
    @JoinColumn(name = "maintenance_record_id",
            foreignKey = @ForeignKey(name = "fk_record_photos_maintenance_record"))
    private MaintenanceRecord maintenanceRecord;

    @ManyToOne(fetch = FetchType.LAZY)
    @OnDelete(action = OnDeleteAction.CASCADE)
    @JoinColumn(name = "fuel_record_id", foreignKey = @ForeignKey(name = "fk_record_photos_fuel_record"))
    private FuelRecord fuelRecord;

    @ManyToOne(fetch = FetchType.LAZY)
    @OnDelete(action = OnDeleteAction.CASCADE)
    @JoinColumn(name = "expense_id", foreignKey = @ForeignKey(name = "fk_record_photos_expense"))
    private Expense expense;

    /** 목록 조회는 이 칸을 읽지 않는 프로젝션만 씀. 엔티티로 읽으면 장마다 2MB */
    @Column(nullable = false, updatable = false, columnDefinition = "mediumblob")
    private byte[] content;

    protected RecordPhoto() {
    }

    private RecordPhoto(Vehicle vehicle, byte[] content) {
        this.publicId = PublicId.generate();
        this.vehicle = vehicle;
        this.content = content;
    }

    public static RecordPhoto of(MaintenanceRecord record, byte[] content) {
        RecordPhoto photo = new RecordPhoto(record.getVehicle(), content);
        photo.maintenanceRecord = record;
        return photo;
    }

    public static RecordPhoto of(FuelRecord record, byte[] content) {
        RecordPhoto photo = new RecordPhoto(record.getVehicle(), content);
        photo.fuelRecord = record;
        return photo;
    }

    public static RecordPhoto of(Expense record, byte[] content) {
        RecordPhoto photo = new RecordPhoto(record.getVehicle(), content);
        photo.expense = record;
        return photo;
    }

    public Long getId() {
        return id;
    }

    public String getPublicId() {
        return publicId;
    }

    public byte[] getContent() {
        return content;
    }
}
