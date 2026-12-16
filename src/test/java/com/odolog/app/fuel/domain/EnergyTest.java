package com.odolog.app.fuel.domain;

import com.odolog.app.vehicle.domain.Powertrain;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static org.assertj.core.api.Assertions.assertThat;

/** 동력이 받는 기록과 에너지마다의 효율 범위 */
class EnergyTest {

    @Test
    @DisplayName("연료차는 주유만, 전기차는 충전만, 플러그인은 둘 다 받는다")
    void allowedByPowertrain() {
        assertThat(Energy.FUEL.allowedFor(Powertrain.COMBUSTION)).isTrue();
        assertThat(Energy.ELECTRIC.allowedFor(Powertrain.COMBUSTION)).isFalse();
        assertThat(Energy.FUEL.allowedFor(Powertrain.ELECTRIC)).isFalse();
        assertThat(Energy.ELECTRIC.allowedFor(Powertrain.ELECTRIC)).isTrue();
        assertThat(Energy.FUEL.allowedFor(Powertrain.PLUG_IN_HYBRID)).isTrue();
        assertThat(Energy.ELECTRIC.allowedFor(Powertrain.PLUG_IN_HYBRID)).isTrue();
    }

    @Test
    @DisplayName("칸을 안 보내면 전기차는 충전, 나머지는 주유다 — 옛 앱의 주유 요청이 그대로 통한다")
    void defaultByPowertrain() {
        assertThat(Energy.defaultFor(Powertrain.COMBUSTION)).isEqualTo(Energy.FUEL);
        assertThat(Energy.defaultFor(Powertrain.PLUG_IN_HYBRID)).isEqualTo(Energy.FUEL);
        assertThat(Energy.defaultFor(Powertrain.ELECTRIC)).isEqualTo(Energy.ELECTRIC);
    }

    @Test
    @DisplayName("효율 범위는 에너지마다 다르다 — 전비 20km/kWh 는 입력 오류, 연비 20km/L 는 평범")
    void realisticRangePerEnergy() {
        BigDecimal twenty = new BigDecimal("20.00");
        assertThat(Energy.FUEL.isImpossible(twenty)).isFalse();
        assertThat(Energy.ELECTRIC.isImpossible(twenty)).isTrue();
        assertThat(Energy.ELECTRIC.isImpossible(new BigDecimal("6.50"))).isFalse();
        assertThat(Energy.ELECTRIC.isImpossible(null)).isFalse();
    }
}
