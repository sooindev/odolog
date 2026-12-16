package com.odolog.app.maintenance;

import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.maintenance.dto.request.CustomServiceTypeRequest;
import com.odolog.app.maintenance.dto.response.CustomServiceTypeResponse;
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
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** 사용자가 만든 정비 종류. 차량에 속하지 않아 /api/vehicles 밖 */
@RestController
@RequestMapping("/api/service-types")
public class CustomServiceTypeController {

    private final CustomServiceTypeService customServiceTypeService;

    public CustomServiceTypeController(CustomServiceTypeService customServiceTypeService) {
        this.customServiceTypeService = customServiceTypeService;
    }

    @GetMapping
    public ResponseEntity<List<CustomServiceTypeResponse>> findMine(@LoginUser Long requesterId) {
        return ResponseEntity.ok(customServiceTypeService.findMine(requesterId).stream()
                .map(CustomServiceTypeResponse::from)
                .toList());
    }

    @PostMapping
    public ResponseEntity<CustomServiceTypeResponse> create(@Valid @RequestBody CustomServiceTypeRequest request,
                                                            @LoginUser Long requesterId) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(CustomServiceTypeResponse.from(customServiceTypeService.create(requesterId, request)));
    }

    /** 전체 교체. 칸 셋을 늘 함께 */
    @PatchMapping("/{typeId}")
    public ResponseEntity<CustomServiceTypeResponse> update(@PathVariable String typeId,
                                                            @Valid @RequestBody CustomServiceTypeRequest request,
                                                            @LoginUser Long requesterId) {
        return ResponseEntity.ok(CustomServiceTypeResponse.from(
                customServiceTypeService.update(requesterId, typeId, request)));
    }

    @DeleteMapping("/{typeId}")
    public ResponseEntity<Void> delete(@PathVariable String typeId, @LoginUser Long requesterId) {
        customServiceTypeService.delete(requesterId, typeId);
        return ResponseEntity.noContent().build();
    }
}
