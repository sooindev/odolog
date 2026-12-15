package com.odolog.app.garage;

import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.maintenance.dto.response.NextServiceResponse;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 다음 정비 시점. 주소는 정비 이력 아래지만 주유 기록까지 읽어 garage 담당
 * 나머지 정비 API 는 MaintenanceRecordController
 */
// 두 컨트롤러가 같은 주소를 나눠 맡음. 문서에서는 한 묶음
@Tag(name = "maintenance-record-controller")
@RestController
@RequestMapping("/api/vehicles/{vehicleId}/maintenance-records")
public class NextServiceController {

    private final NextServiceQueryService nextServiceQueryService;

    public NextServiceController(NextServiceQueryService nextServiceQueryService) {
        this.nextServiceQueryService = nextServiceQueryService;
    }

    /** 전체 종류의 다음 정비 시점. 이력 있는 종류만 */
    @GetMapping("/next-services")
    public ResponseEntity<List<NextServiceResponse>> calculateAllNextServices(
            @PathVariable String vehicleId, @LoginUser Long requesterId) {
        return ResponseEntity.ok(nextServiceQueryService.calculateAll(requesterId, vehicleId));
    }
}
