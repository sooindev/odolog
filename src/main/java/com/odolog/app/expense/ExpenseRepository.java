package com.odolog.app.expense;

import com.odolog.app.expense.domain.Expense;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ExpenseRepository extends JpaRepository<Expense, Long> {

    Page<Expense> findByVehicleId(Long vehicleId, Pageable pageable);

    Optional<Expense> findByPublicIdAndVehicleId(String publicId, Long vehicleId);

    /** 한 차량 전부. 가져오기의 중복 판정용 */
    List<Expense> findByVehicleId(Long vehicleId);

    /** 한 사용자의 전체 지출. 홈 요약·내보내기가 한 번에 읽음 */
    List<Expense> findByVehicle_Owner_IdOrderByExpenseDateDescIdDesc(Long ownerId);

    /** 차량 하나의 행을 DELETE 한 문장으로. 앞서 넣은 행이 먼저 반영되게 flush */
    @Modifying(flushAutomatically = true)
    @Query("delete from Expense e where e.vehicle.id = :vehicleId")
    int deleteByVehicleId(@Param("vehicleId") Long vehicleId);
}
