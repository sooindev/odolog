package com.odolog.app.share;

import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.ApiException;
import com.odolog.app.common.exception.type.ForbiddenAccessException;
import com.odolog.app.common.exception.type.InvalidRequestException;
import com.odolog.app.common.exception.type.ResourceNotFoundException;
import com.odolog.app.fuel.FuelRecordRepository;
import com.odolog.app.fuel.FuelRecordService;
import com.odolog.app.fuel.dto.request.FuelRecordRegisterRequest;
import com.odolog.app.garage.VehicleListService;
import com.odolog.app.garage.VehicleRemovalService;
import com.odolog.app.user.UserRepository;
import com.odolog.app.user.domain.User;
import com.odolog.app.vehicle.VehicleMemberRepository;
import com.odolog.app.vehicle.VehicleRepository;
import com.odolog.app.vehicle.VehicleService;
import com.odolog.app.vehicle.domain.Vehicle;
import com.odolog.app.vehicle.dto.request.UpdateOdometerRequest;
import com.odolog.app.vehicle.dto.request.VehicleRegisterRequest;
import com.odolog.app.vehicle.dto.response.VehicleResponse;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.data.domain.PageRequest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.doAnswer;

/**
 * 공유를 실제 DB 로. 초대 → 수락 → 기록 쓰기, 주인만의 일은 403, 남은 404, 차량 삭제·탈퇴의 연쇄
 * 이 클래스에 @Transactional 금지. 서비스 설정이 무시됨
 */
@SpringBootTest
class VehicleShareFlowTest {

    @Autowired
    private VehicleShareService shareService;

    @Autowired
    private VehicleService vehicleService;

    @Autowired
    private VehicleRemovalService vehicleRemovalService;

    @Autowired
    private VehicleListService vehicleListService;

    @Autowired
    private FuelRecordService fuelRecordService;

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private VehicleRepository vehicleRepository;

    @Autowired
    private VehicleMemberRepository memberRepository;

    @Autowired
    private VehicleInvitationRepository invitationRepository;

    @Autowired
    private FuelRecordRepository fuelRecordRepository;

    // 메일 대신 링크 토큰을 받음
    @MockitoBean
    private VehicleInvitationMailer mailer;

    private final List<String> sentTokens = new ArrayList<>();

    private User owner;
    private User friend;
    private User stranger;
    private Vehicle vehicle;

    @BeforeEach
    void setUp() {
        owner = userRepository.save(new User("owner@odolog.com", "hash", "주인"));
        friend = userRepository.save(new User("friend@odolog.com", "hash", "친구"));
        stranger = userRepository.save(new User("stranger@odolog.com", "hash", "남"));
        vehicle = vehicleService.register(owner.getId(),
                new VehicleRegisterRequest("12가3456", "현대", "아반떼", 2023, 1000));

        doAnswer(invocation -> sentTokens.add(invocation.getArgument(1)))
                .when(mailer).sendInvitation(anyString(), anyString(), anyString(), anyString(), anyInt(), any());
    }

    @AfterEach
    void tearDown() {
        fuelRecordRepository.deleteAll();
        invitationRepository.deleteAll();
        memberRepository.deleteAll();
        vehicleRepository.deleteAll();
        userRepository.deleteAll();
    }

    @Test
    @DisplayName("초대를 수락하면 기록을 읽고 적고, 목록에 공유받은 차로 보인다")
    void acceptThenWrite() {
        VehicleResponse accepted = accept(friend);

        assertThat(accepted.role()).isEqualTo(VehicleResponse.MEMBER);
        assertThat(accepted.ownerNickname()).isEqualTo("주인");
        assertThat(invitationRepository.count()).isZero();

        fuelRecordService.register(friend.getId(), vehicle.getPublicId(),
                new FuelRecordRegisterRequest(LocalDate.now(), 1500, new BigDecimal("40"), 60000, null));
        assertThat(vehicleRepository.findById(vehicle.getId()).orElseThrow().getOdometer()).isEqualTo(1500);

        List<VehicleResponse> list = vehicleListService.findMyVehicles(friend.getId(), PageRequest.of(0, 20)).getContent();
        assertThat(list).extracting(VehicleResponse::id).containsExactly(vehicle.getPublicId());
        assertThat(list.get(0).role()).isEqualTo(VehicleResponse.MEMBER);
    }

    @Test
    @DisplayName("공유받은 사람이 주인만의 일을 하면 403, 공유받지 않은 사람은 404")
    void ownerOnlyIsForbiddenForMembers() {
        accept(friend);
        String id = vehicle.getPublicId();

        assertThatThrownBy(() -> vehicleRemovalService.delete(friend.getId(), id))
                .isInstanceOf(ForbiddenAccessException.class);
        assertThatThrownBy(() -> vehicleService.updateOdometer(friend.getId(), id, new UpdateOdometerRequest(500, true)))
                .isInstanceOf(ForbiddenAccessException.class);
        assertThatThrownBy(() -> shareService.find(friend.getId(), id))
                .isInstanceOf(ForbiddenAccessException.class);

        assertThatThrownBy(() -> vehicleService.findAccessibleVehicle(stranger.getId(), id))
                .isInstanceOf(ResourceNotFoundException.class);
        assertThatThrownBy(() -> vehicleRemovalService.delete(stranger.getId(), id))
                .isInstanceOf(ResourceNotFoundException.class);
    }

    @Test
    @DisplayName("링크는 한 번만 쓰이고, 다시 보내면 앞 링크는 못 쓴다")
    void linkIsSingleUse() {
        shareService.invite(owner.getId(), vehicle.getPublicId(), "friend@odolog.com");
        shareService.invite(owner.getId(), vehicle.getPublicId(), "FRIEND@odolog.com");
        String first = sentTokens.get(0);
        String second = sentTokens.get(1);

        assertThat(invitationRepository.count()).isEqualTo(1);
        assertCode(() -> shareService.accept(friend.getId(), first), ErrorCode.SHARE_LINK_INVALID);
        shareService.accept(friend.getId(), second);
        assertCode(() -> shareService.accept(friend.getId(), second), ErrorCode.SHARE_LINK_INVALID);
    }

    @Test
    @DisplayName("자기 주소로 초대하거나 자기 차의 링크를 수락하면 400")
    void selfShareIsRejected() {
        assertThatThrownBy(() -> shareService.invite(owner.getId(), vehicle.getPublicId(), "OWNER@odolog.com"))
                .isInstanceOf(InvalidRequestException.class);

        shareService.invite(owner.getId(), vehicle.getPublicId(), "someone@odolog.com");
        assertCode(() -> shareService.accept(owner.getId(), sentTokens.get(0)), ErrorCode.SHARE_SELF);
    }

    @Test
    @DisplayName("주인이 내보내거나 그 사람이 그만두면 다시 404")
    void removeAndLeave() {
        accept(friend);
        String memberId = shareService.find(owner.getId(), vehicle.getPublicId()).members().get(0).id();
        shareService.removeMember(owner.getId(), vehicle.getPublicId(), memberId);
        assertThatThrownBy(() -> vehicleService.findAccessibleVehicle(friend.getId(), vehicle.getPublicId()))
                .isInstanceOf(ResourceNotFoundException.class);

        accept(friend);
        shareService.leave(friend.getId(), vehicle.getPublicId());
        assertThat(memberRepository.count()).isZero();
    }

    @Test
    @DisplayName("차량을 지우거나 공유받은 사람이 탈퇴하면 공유도 DB 가 함께 지운다")
    void cascades() {
        accept(friend);
        shareService.invite(owner.getId(), vehicle.getPublicId(), "later@odolog.com");

        userRepository.deleteById(friend.getId());
        assertThat(memberRepository.count()).isZero();

        vehicleRemovalService.delete(owner.getId(), vehicle.getPublicId());
        assertThat(invitationRepository.count()).isZero();
    }

    private VehicleResponse accept(User user) {
        shareService.invite(owner.getId(), vehicle.getPublicId(), user.getEmail());
        return shareService.accept(user.getId(), sentTokens.get(sentTokens.size() - 1));
    }

    private static void assertCode(Runnable action, ErrorCode code) {
        assertThatThrownBy(action::run).isInstanceOfSatisfying(ApiException.class,
                e -> assertThat(e.getCode()).isEqualTo(code));
    }
}
