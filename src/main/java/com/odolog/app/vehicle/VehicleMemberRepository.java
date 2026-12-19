package com.odolog.app.vehicle;

import com.odolog.app.vehicle.domain.VehicleMember;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface VehicleMemberRepository extends JpaRepository<VehicleMember, Long> {

    boolean existsByVehicleIdAndUserId(Long vehicleId, Long userId);

    long countByVehicleId(Long vehicleId);

    /** 주인의 공유 목록. 이름·주소를 같이 읽음 */
    @EntityGraph(attributePaths = "user")
    List<VehicleMember> findByVehicleIdOrderByIdAsc(Long vehicleId);

    /** 주인이 내보냄. DELETE 한 문장 */
    @Modifying
    @Query("delete from VehicleMember m where m.publicId = :publicId and m.vehicle.id = :vehicleId")
    int deleteByPublicIdAndVehicleId(@Param("publicId") String publicId, @Param("vehicleId") Long vehicleId);

    /** 공유받은 사람이 그만둠 */
    @Modifying
    @Query("delete from VehicleMember m where m.vehicle.id = :vehicleId and m.user.id = :userId")
    int deleteByVehicleIdAndUserId(@Param("vehicleId") Long vehicleId, @Param("userId") Long userId);
}
