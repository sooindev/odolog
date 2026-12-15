package com.odolog.app.renewal;

import com.odolog.app.renewal.domain.Renewal;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface RenewalRepository extends JpaRepository<Renewal, Long> {

    /** 한 차량 전부, 마감 이른 순. 차에 몇 개 안 되어 페이지 없음 */
    List<Renewal> findByVehicleIdOrderByDueDateAscIdAsc(Long vehicleId);

    Optional<Renewal> findByPublicIdAndVehicleId(String publicId, Long vehicleId);

    /** 한 사용자의 전체. 홈 요약·내보내기가 한 번에 읽음 */
    List<Renewal> findByVehicle_Owner_IdOrderByDueDateAscIdAsc(Long ownerId);

    /** 차량 하나의 행을 DELETE 한 문장으로. 앞서 넣은 행이 먼저 반영되게 flush */
    @Modifying(flushAutomatically = true)
    @Query("delete from Renewal r where r.vehicle.id = :vehicleId")
    int deleteByVehicleId(@Param("vehicleId") Long vehicleId);
}
