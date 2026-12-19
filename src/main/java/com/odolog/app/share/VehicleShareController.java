package com.odolog.app.share;

import com.odolog.app.common.auth.LoginUser;
import com.odolog.app.share.dto.request.ShareInviteRequest;
import com.odolog.app.share.dto.request.ShareTokenRequest;
import com.odolog.app.share.dto.response.InvitationPreviewResponse;
import com.odolog.app.share.dto.response.VehicleShareResponse;
import com.odolog.app.vehicle.dto.response.VehicleResponse;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/** 차량 공유. 주인의 관리 넷(조회·초대·취소·내보내기)과 받은 사람의 셋(안내·수락·그만두기) */
@Tag(name = "shares")
@RestController
public class VehicleShareController {

    private final VehicleShareService shareService;

    public VehicleShareController(VehicleShareService shareService) {
        this.shareService = shareService;
    }

    @GetMapping("/api/vehicles/{vehicleId}/shares")
    public ResponseEntity<VehicleShareResponse> find(@PathVariable String vehicleId, @LoginUser Long requesterId) {
        return ResponseEntity.ok(shareService.find(requesterId, vehicleId));
    }

    /** 받는 주소가 가입돼 있든 아니든 204 */
    @PostMapping("/api/vehicles/{vehicleId}/shares/invitations")
    public ResponseEntity<Void> invite(@PathVariable String vehicleId, @Valid @RequestBody ShareInviteRequest request,
                                       @LoginUser Long requesterId) {
        shareService.invite(requesterId, vehicleId, request.email());
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/api/vehicles/{vehicleId}/shares/invitations/{invitationId}")
    public ResponseEntity<Void> cancelInvitation(@PathVariable String vehicleId, @PathVariable String invitationId,
                                                 @LoginUser Long requesterId) {
        shareService.cancelInvitation(requesterId, vehicleId, invitationId);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/api/vehicles/{vehicleId}/shares/members/{memberId}")
    public ResponseEntity<Void> removeMember(@PathVariable String vehicleId, @PathVariable String memberId,
                                             @LoginUser Long requesterId) {
        shareService.removeMember(requesterId, vehicleId, memberId);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/api/vehicles/{vehicleId}/shares/me")
    public ResponseEntity<Void> leave(@PathVariable String vehicleId, @LoginUser Long requesterId) {
        shareService.leave(requesterId, vehicleId);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/api/vehicle-invitations/preview")
    public ResponseEntity<InvitationPreviewResponse> preview(@Valid @RequestBody ShareTokenRequest request,
                                                             @LoginUser Long requesterId) {
        return ResponseEntity.ok(shareService.preview(requesterId, request.token()));
    }

    /** 수락한 차량을 돌려줌. 화면이 그 차로 감 */
    @PostMapping("/api/vehicle-invitations/accept")
    public ResponseEntity<VehicleResponse> accept(@Valid @RequestBody ShareTokenRequest request,
                                                  @LoginUser Long requesterId) {
        return ResponseEntity.ok(shareService.accept(requesterId, request.token()));
    }
}
