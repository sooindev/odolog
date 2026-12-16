package com.odolog.app.maintenance;

import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.ConflictException;
import com.odolog.app.common.exception.type.InvalidRequestException;
import com.odolog.app.common.exception.type.ResourceNotFoundException;
import com.odolog.app.common.validation.InputLimits;
import com.odolog.app.common.validation.InputText;
import com.odolog.app.maintenance.domain.CustomServiceType;
import com.odolog.app.maintenance.domain.MaintenanceRecord;
import com.odolog.app.maintenance.dto.request.CustomServiceTypeRequest;
import com.odolog.app.user.UserService;
import com.odolog.app.user.domain.User;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/** 사용자가 만든 정비 종류. 사용자 단위라 차량 잠금 없이, 기록과의 순서는 종류 행 잠금으로 */
@Service
@Transactional(readOnly = true)
public class CustomServiceTypeService {

    private final CustomServiceTypeRepository customServiceTypeRepository;
    private final MaintenanceRecordRepository maintenanceRecordRepository;
    private final UserService userService;

    public CustomServiceTypeService(CustomServiceTypeRepository customServiceTypeRepository,
                                    MaintenanceRecordRepository maintenanceRecordRepository,
                                    UserService userService) {
        this.customServiceTypeRepository = customServiceTypeRepository;
        this.maintenanceRecordRepository = maintenanceRecordRepository;
        this.userService = userService;
    }

    /** 이름 순 */
    public List<CustomServiceType> findMine(Long requesterId) {
        return customServiceTypeRepository.findByOwnerIdOrderByNameAscIdAsc(requesterId);
    }

    @Transactional
    public CustomServiceType create(Long requesterId, CustomServiceTypeRequest request) {
        // 사용자 행 잠금. 동시에 만든 둘이 함께 상한을 넘지 않게
        User owner = userService.findByIdForUpdate(requesterId);
        String name = InputText.required(request.name(), "name");
        requireInterval(request);
        if (customServiceTypeRepository.existsByOwnerIdAndName(requesterId, name)) {
            throw duplicate(name);
        }
        if (customServiceTypeRepository.countByOwnerId(requesterId) >= InputLimits.MAX_CUSTOM_SERVICE_TYPES) {
            throw new ConflictException(ErrorCode.SERVICE_TYPE_LIMIT,
                    "정비 종류는 %d개까지 만들 수 있습니다.".formatted(InputLimits.MAX_CUSTOM_SERVICE_TYPES));
        }
        return customServiceTypeRepository.save(new CustomServiceType(owner,
                name, request.intervalKm(), request.intervalMonths()));
    }

    /** 주기를 고치면 이 종류를 쓰는 모든 차의 다음 정비가 바뀜 */
    @Transactional
    public CustomServiceType update(Long requesterId, String typeId, CustomServiceTypeRequest request) {
        CustomServiceType type = findOwned(requesterId, typeId);
        String name = InputText.required(request.name(), "name");
        requireInterval(request);
        if (customServiceTypeRepository.existsByOwnerIdAndNameAndIdNot(requesterId, name, type.getId())) {
            throw duplicate(name);
        }
        type.change(name, request.intervalKm(), request.intervalMonths());
        return type;
    }

    /** 가리키던 기록은 기타로 남고 이름은 설명으로 옮김. 기록을 지우지 않음 */
    @Transactional
    public void delete(Long requesterId, String typeId) {
        CustomServiceType type = customServiceTypeRepository.findLockedByPublicIdAndOwnerId(typeId, requesterId)
                .orElseThrow(() -> notFound(typeId));
        for (MaintenanceRecord record : maintenanceRecordRepository.findByCustomTypeId(type.getId())) {
            record.detachCustomType();
        }
        // 기록 갱신이 삭제보다 먼저 나가게(외래키)
        maintenanceRecordRepository.flush();
        customServiceTypeRepository.delete(type);
    }

    /** 기록이 가리킬 종류. 지우는 중이면 끝날 때까지 기다림 */
    public CustomServiceType findForRecord(Long ownerId, String typeId) {
        return customServiceTypeRepository.findSharedByPublicIdAndOwnerId(typeId, ownerId)
                .orElseThrow(() -> notFound(typeId));
    }

    /** 탈퇴 전용. 기록을 먼저 지운 뒤, 사용자보다 먼저 */
    @Transactional
    public void deleteAllOwnedBy(Long ownerId) {
        customServiceTypeRepository.deleteByOwnerId(ownerId);
    }

    private CustomServiceType findOwned(Long requesterId, String typeId) {
        return customServiceTypeRepository.findByPublicIdAndOwnerId(typeId, requesterId)
                .orElseThrow(() -> notFound(typeId));
    }

    /** 주기가 없는 종류는 다음 정비를 말할 수 없음. 이름만 필요하면 기타 + 설명 */
    private static void requireInterval(CustomServiceTypeRequest request) {
        if (request.intervalKm() == null && request.intervalMonths() == null) {
            throw new InvalidRequestException(ErrorCode.VALIDATION_FAILED,
                    "intervalKm: 주기를 km·개월 중 하나 이상 적어야 합니다.", "intervalKm");
        }
    }

    private static ConflictException duplicate(String name) {
        return new ConflictException(ErrorCode.SERVICE_TYPE_DUPLICATE, "이미 같은 이름의 정비 종류가 있습니다: " + name);
    }

    private static ResourceNotFoundException notFound(String typeId) {
        return new ResourceNotFoundException(ErrorCode.SERVICE_TYPE_NOT_FOUND, "존재하지 않는 정비 종류입니다: " + typeId);
    }
}
