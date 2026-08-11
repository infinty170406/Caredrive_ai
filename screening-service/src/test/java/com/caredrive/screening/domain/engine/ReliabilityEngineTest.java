package com.caredrive.screening.domain.engine;

import com.caredrive.screening.api.v1.dto.ReliabilityInformationDto;
import com.caredrive.screening.api.v1.dto.VisualFieldTestDto;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static org.junit.jupiter.api.Assertions.*;

class ReliabilityEngineTest {

    private final ReliabilityEngine engine = new ReliabilityEngine();

    @Test
    void testReliabilityEvaluation() {
        ReliabilityInformationDto info = new ReliabilityInformationDto(0, 0, BigDecimal.ZERO, new BigDecimal("95.0"));
        VisualFieldTestDto vf = new VisualFieldTestDto("BINOCULAR", null, null, null, null, null, 0, 0, 0);

        ReliabilityEngine.ReliabilityResult result = engine.evaluateReliability(info, vf);
        assertEquals(ReliabilityEngine.ReliabilityLevel.EXCELLENT, result.getLevel());
        assertEquals(0, result.getFalsePositives());
    }
}
