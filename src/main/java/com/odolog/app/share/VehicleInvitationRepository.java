package com.odolog.app.share;

import com.odolog.app.share.domain.VehicleInvitation;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface VehicleInvitationRepository extends JpaRepository<VehicleInvitation, Long> {

    /** 행 잠금. 같은 링크를 두 번 눌러도 한 번만 들어감. 차량 행을 잠근 뒤에 부름 */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<VehicleInvitation> findByTokenHash(String tokenHash);

    /** 아직 쓸 수 있는 초대의 차량. 잠금 없이. 수락이 차량 행을 먼저 잠그려고 씀 */
    @Query("select i.vehicle.id from VehicleInvitation i where i.tokenHash = :tokenHash and i.expiresAt > :now")
    Optional<Long> findUsableVehicleId(@Param("tokenHash") String tokenHash, @Param("now") LocalDateTime now);

    /** 수락 화면의 안내. 차와 주인을 같이 읽음 */
    @Query("select i from VehicleInvitation i join fetch i.vehicle v join fetch v.owner"
            + " where i.tokenHash = :tokenHash and i.expiresAt > :now")
    Optional<VehicleInvitation> findUsableWithVehicle(@Param("tokenHash") String tokenHash,
                                                      @Param("now") LocalDateTime now);

    List<VehicleInvitation> findByVehicleIdAndExpiresAtAfterOrderByIdAsc(Long vehicleId, LocalDateTime now);

    long countByVehicleId(Long vehicleId);

    @Modifying
    @Query("delete from VehicleInvitation i where i.vehicle.id = :vehicleId and i.expiresAt <= :now")
    int deleteExpired(@Param("vehicleId") Long vehicleId, @Param("now") LocalDateTime now);

    /** 같은 주소로 다시 보냄. 같은 주소인지는 DB 정렬 규칙이 판단 */
    @Modifying
    @Query("delete from VehicleInvitation i where i.vehicle.id = :vehicleId and i.email = :email")
    int deleteByVehicleIdAndEmail(@Param("vehicleId") Long vehicleId, @Param("email") String email);

    @Modifying
    @Query("delete from VehicleInvitation i where i.publicId = :publicId and i.vehicle.id = :vehicleId")
    int deleteByPublicIdAndVehicleId(@Param("publicId") String publicId, @Param("vehicleId") Long vehicleId);
}
