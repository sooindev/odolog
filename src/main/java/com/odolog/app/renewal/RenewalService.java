package com.odolog.app.renewal;

import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.ConflictException;
import com.odolog.app.common.exception.type.ResourceNotFoundException;
import com.odolog.app.renewal.domain.Renewal;
import com.odolog.app.renewal.dto.request.RenewalRequest;
import com.odolog.app.renewal.dto.response.RenewalResponse;
import com.odolog.app.user.UserToday;
import com.odolog.app.vehicle.VehicleService;
import com.odolog.app.vehicle.domain.Vehicle;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

@Service
@Transactional(readOnly = true)
public class RenewalService {

    private final RenewalRepository renewalRepository;
    private final VehicleService vehicleService;
    private final UserToday userToday;

    public RenewalService(RenewalRepository renewalRepository, VehicleService vehicleService, UserToday userToday) {
        this.renewalRepository = renewalRepository;
        this.vehicleService = vehicleService;
        this.userToday = userToday;
    }

    /** 마감 이른 순. 판정은 사용자의 오늘 */
    public List<RenewalResponse> findByVehicle(Long requesterId, String vehicleId) {
        Vehicle vehicle = vehicleService.findAccessibleVehicle(requesterId, vehicleId);
        LocalDate today = userToday.of(requesterId);
        return renewalRepository.findByVehicleIdOrderByDueDateAscIdAsc(vehicle.getId()).stream()
                .map(renewal -> RenewalResponse.of(renewal, today))
                .toList();
    }

    @Transactional
    public RenewalResponse register(Long requesterId, String vehicleId, RenewalRequest request) {
        // 차량 행 잠금. 삭제 중인 차에 끼어들면 차량 DELETE 가 FK 로 500
        Vehicle vehicle = vehicleService.findAccessibleVehicleForUpdate(requesterId, vehicleId);
        LocalDate today = userToday.of(requesterId);
        Renewal.rejectOutOfRange(today, request.dueDate(), "dueDate");

        Renewal renewal = renewalRepository.save(new Renewal(vehicle, request.kind(),
                Renewal.cleanName(request.kind(), request.name()), request.dueDate(), request.repeatMonths()));
        return RenewalResponse.of(renewal, today);
    }

    @Transactional
    public RenewalResponse update(Long requesterId, String vehicleId, String renewalId, RenewalRequest request) {
        Vehicle vehicle = vehicleService.findAccessibleVehicleForUpdate(requesterId, vehicleId);
        Renewal renewal = findInVehicle(vehicle.getId(), renewalId);
        LocalDate today = userToday.of(requesterId);
        Renewal.rejectOutOfRange(today, request.dueDate(), "dueDate");

        renewal.change(request.kind(), Renewal.cleanName(request.kind(), request.name()),
                request.dueDate(), request.repeatMonths());
        return RenewalResponse.of(renewal, today);
    }

    /** 했음. 반복이면 다음 마감으로, 한 번뿐이면 지움. seenDueDate 가 있으면 지금 마감일과 같을 때만 */
    @Transactional
    public void complete(Long requesterId, String vehicleId, String renewalId, LocalDate seenDueDate) {
        Vehicle vehicle = vehicleService.findAccessibleVehicleForUpdate(requesterId, vehicleId);
        Renewal renewal = findInVehicle(vehicle.getId(), renewalId);
        // 차량 잠금 뒤에 비교. 앞선 했음이 넘긴 마감일이 보임
        if (seenDueDate != null && !seenDueDate.equals(renewal.getDueDate())) {
            throw new ConflictException(ErrorCode.CONCURRENT_UPDATE,
                    "이미 처리된 일정입니다: " + renewalId + " (마감 " + renewal.getDueDate() + ")");
        }

        if (renewal.repeats()) {
            renewal.complete(userToday.of(requesterId));
        } else {
            renewalRepository.delete(renewal);
        }
    }

    @Transactional
    public void delete(Long requesterId, String vehicleId, String renewalId) {
        Vehicle vehicle = vehicleService.findAccessibleVehicleForUpdate(requesterId, vehicleId);
        renewalRepository.delete(findInVehicle(vehicle.getId(), renewalId));
    }

    /** 한 차량의 일정 전부 삭제. 차량 삭제 조율 전용, 소유 확인은 부르는 쪽 */
    @Transactional
    public void deleteAllOf(Long vehicleId) {
        renewalRepository.deleteByVehicleId(vehicleId);
    }

    private Renewal findInVehicle(Long vehicleId, String renewalId) {
        return renewalRepository.findByPublicIdAndVehicleId(renewalId, vehicleId)
                .orElseThrow(() -> new ResourceNotFoundException(ErrorCode.RENEWAL_NOT_FOUND,
                        "존재하지 않는 일정입니다: " + renewalId));
    }
}
