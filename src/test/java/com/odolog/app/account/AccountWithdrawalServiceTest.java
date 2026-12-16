package com.odolog.app.account;

import com.odolog.app.account.dto.request.WithdrawRequest;
import com.odolog.app.common.exception.ErrorCode;
import com.odolog.app.common.exception.type.AuthenticationFailedException;
import com.odolog.app.garage.VehicleRemovalService;
import com.odolog.app.maintenance.CustomServiceTypeService;
import com.odolog.app.user.UserService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.transaction.PlatformTransactionManager;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AccountWithdrawalServiceTest {

    @Mock
    private UserService userService;

    @Mock
    private VehicleRemovalService vehicleRemovalService;

    @Mock
    private CustomServiceTypeService customServiceTypeService;

    // TransactionTemplate 이 부르는 대상. 목이라 실제 트랜잭션 없음
    @Mock
    private PlatformTransactionManager transactionManager;

    @InjectMocks
    private AccountWithdrawalService accountWithdrawalService;

    @Test
    @DisplayName("비밀번호 확인 → 해시 그대로인지 보며 잠금 → 차량 삭제 → 만든 정비 종류 삭제 → 사용자 삭제 순서로 진행한다")
    void withdrawFollowsOrder() {
        when(userService.verifyPassword(1L, "password1234")).thenReturn("verified-hash");

        accountWithdrawalService.withdraw(1L, new WithdrawRequest("password1234"));

        InOrder order = inOrder(userService, vehicleRemovalService, customServiceTypeService);
        order.verify(userService).verifyPassword(1L, "password1234");
        order.verify(userService).lockIfPasswordUnchanged(1L, "verified-hash");
        order.verify(vehicleRemovalService).deleteAllOwnedBy(1L);
        order.verify(customServiceTypeService).deleteAllOwnedBy(1L);
        order.verify(userService).delete(1L);
    }

    @Test
    @DisplayName("비밀번호가 틀리면 차량도 사용자도 지우지 않는다")
    void withdrawWithWrongPasswordDeletesNothing() {
        doThrow(new AuthenticationFailedException(ErrorCode.WRONG_PASSWORD, "현재 비밀번호가 올바르지 않습니다."))
                .when(userService).verifyPassword(1L, "wrongpassword");

        assertThatThrownBy(() -> accountWithdrawalService.withdraw(1L, new WithdrawRequest("wrongpassword")))
                .isInstanceOf(AuthenticationFailedException.class);

        // 롤백이 아닌 순서로 차단
        verify(vehicleRemovalService, never()).deleteAllOwnedBy(1L);
        verify(userService, never()).delete(1L);
    }
}
