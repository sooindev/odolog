package com.odolog.app.renewal;

import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.renewal.dto.request.RenewalRequest;
import com.odolog.app.renewal.dto.response.RenewalResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;

/** 날짜로 돌아오는 일(정기검사·보험 만기·자동차세) */
@RestController
@RequestMapping("/api/vehicles/{vehicleId}/renewals")
public class RenewalController {

    private final RenewalService renewalService;

    public RenewalController(RenewalService renewalService) {
        this.renewalService = renewalService;
    }

    @GetMapping
    public ResponseEntity<List<RenewalResponse>> findByVehicle(@PathVariable String vehicleId,
                                                               @LoginUser Long requesterId) {
        return ResponseEntity.ok(renewalService.findByVehicle(requesterId, vehicleId));
    }

    @PostMapping
    public ResponseEntity<RenewalResponse> register(@PathVariable String vehicleId,
                                                    @Valid @RequestBody RenewalRequest request,
                                                    @LoginUser Long requesterId) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(renewalService.register(requesterId, vehicleId, request));
    }

    /** 전체 교체지만 PATCH. 정비 주기 변경과 같은 이유(PUT 추가 비용 회피, 칸을 늘 함께 전송) */
    @PatchMapping("/{renewalId}")
    public ResponseEntity<RenewalResponse> update(@PathVariable String vehicleId,
                                                  @PathVariable String renewalId,
                                                  @Valid @RequestBody RenewalRequest request,
                                                  @LoginUser Long requesterId) {
        return ResponseEntity.ok(renewalService.update(requesterId, vehicleId, renewalId, request));
    }

    /**
     * 했음. 204 후 화면이 목록 재조회(한 번뿐인 일은 사라짐)
     * dueDate 는 화면이 본 마감일. 다르면 409. 연타·재시도가 두 주기를 넘기지 않게(옛 앱은 안 보냄)
     */
    @PostMapping("/{renewalId}/complete")
    public ResponseEntity<Void> complete(@PathVariable String vehicleId,
                                         @PathVariable String renewalId,
                                         @RequestParam(required = false) LocalDate dueDate,
                                         @LoginUser Long requesterId) {
        renewalService.complete(requesterId, vehicleId, renewalId, dueDate);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/{renewalId}")
    public ResponseEntity<Void> delete(@PathVariable String vehicleId,
                                       @PathVariable String renewalId,
                                       @LoginUser Long requesterId) {
        renewalService.delete(requesterId, vehicleId, renewalId);
        return ResponseEntity.noContent().build();
    }
}
