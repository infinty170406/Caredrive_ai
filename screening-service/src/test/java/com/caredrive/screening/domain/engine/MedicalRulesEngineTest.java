package com.caredrive.screening.domain.engine;

import com.caredrive.screening.domain.model.ScreeningStatus;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static org.junit.jupiter.api.Assertions.*;

class MedicalRulesEngineTest {

    private final MedicalRulesEngine engine = new MedicalRulesEngine();

    @Test
    void testGroup1LightVehiclePass() {
        MedicalRulesEngine.MedicalVerdictResult result = engine.evaluateRegulatoryRules(
                "B",
                false,
                new BigDecimal("0.8"),
                new BigDecimal("0.7"),
                new BigDecimal("12.0"),
                null
        );

        assertEquals(ScreeningStatus.APTE, result.getStatus());
        assertTrue(result.isGlobalEligibility());
        assertTrue(result.getRegulatoryFailures().isEmpty());
    }

    @Test
    void testGroup2HeavyVehicleFailure() {
        MedicalRulesEngine.MedicalVerdictResult result = engine.evaluateRegulatoryRules(
                "C",
                true,
                new BigDecimal("0.5"),
                new BigDecimal("0.4"),
                new BigDecimal("15.0"),
                null
        );

        assertEquals(ScreeningStatus.CONDITIONNEL, result.getStatus());
        assertFalse(result.getRegulatoryFailures().isEmpty());
    }
}
