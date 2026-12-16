package com.odolog.app.maintenance;

import com.odolog.app.maintenance.domain.CustomServiceType;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface CustomServiceTypeRepository extends JpaRepository<CustomServiceType, Long> {

    List<CustomServiceType> findByOwnerIdOrderByNameAscIdAsc(Long ownerId);

    Optional<CustomServiceType> findByPublicIdAndOwnerId(String publicId, Long ownerId);

    /** 지우기 전 잠금. 이 종류를 가리키는 기록 쓰기가 끝나길 기다림 */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<CustomServiceType> findLockedByPublicIdAndOwnerId(String publicId, Long ownerId);

    /** 기록이 가리키기 전 공유 잠금. 지우는 중이면 기다린 뒤 404(외래키 500 대신) */
    @Lock(LockModeType.PESSIMISTIC_READ)
    Optional<CustomServiceType> findSharedByPublicIdAndOwnerId(String publicId, Long ownerId);

    /** 같은 이름인지는 DB 정렬 규칙으로. 가져오기 전용 */
    Optional<CustomServiceType> findByOwnerIdAndName(Long ownerId, String name);

    long countByOwnerId(Long ownerId);

    /** 이름 중복. 자기 자신 제외(수정) */
    boolean existsByOwnerIdAndName(Long ownerId, String name);

    boolean existsByOwnerIdAndNameAndIdNot(Long ownerId, String name, Long id);

    /** 탈퇴 전용. 기록을 먼저 지운 뒤 */
    @Modifying(flushAutomatically = true)
    @Query("delete from CustomServiceType t where t.owner.id = :ownerId")
    int deleteByOwnerId(@Param("ownerId") Long ownerId);
}
