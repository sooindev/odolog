package com.odolog.app.photo;

import com.odolog.app.photo.domain.RecordPhoto;
import com.odolog.app.photo.dto.response.RecordPhotoResponse;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface RecordPhotoRepository extends JpaRepository<RecordPhoto, Long> {

    long countByMaintenanceRecordId(Long recordId);

    long countByFuelRecordId(Long recordId);

    long countByExpenseId(Long recordId);

    /** 계정 전체 장수. 총량 상한 */
    long countByVehicle_Owner_Id(Long ownerId);

    /** 한 차량의 사진 목록. 내용(content)은 읽지 않음 */
    @Query("""
            select new com.odolog.app.photo.dto.response.RecordPhotoResponse(
                p.publicId, coalesce(m.publicId, f.publicId, e.publicId))
            from RecordPhoto p
            left join p.maintenanceRecord m
            left join p.fuelRecord f
            left join p.expense e
            where p.vehicle.id = :vehicleId
            order by p.id""")
    List<RecordPhotoResponse> findListByVehicleId(@Param("vehicleId") Long vehicleId);

    /** 내용만. 엔티티째 읽지 않음 */
    @Query("select p.content from RecordPhoto p where p.publicId = :publicId and p.vehicle.id = :vehicleId")
    Optional<byte[]> findContent(@Param("publicId") String publicId, @Param("vehicleId") Long vehicleId);

    /** 읽지 않고 한 문장으로. 지운 행 수로 있었는지 판단 */
    @Modifying(flushAutomatically = true)
    @Query("delete from RecordPhoto p where p.publicId = :publicId and p.vehicle.id = :vehicleId")
    int deleteByPublicIdAndVehicleId(@Param("publicId") String publicId, @Param("vehicleId") Long vehicleId);
}
