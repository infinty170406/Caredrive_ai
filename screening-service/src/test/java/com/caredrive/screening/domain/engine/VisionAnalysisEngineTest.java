package com.caredrive.screening.domain.engine;

import com.caredrive.screening.api.v1.dto.GlareTestDto;
import com.caredrive.screening.api.v1.dto.GlareTrialDto;
import com.caredrive.screening.api.v1.dto.SnellenTestDto;
import com.caredrive.screening.api.v1.dto.VisualFieldStimulusDto;
import com.caredrive.screening.api.v1.dto.VisualFieldTestDto;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class VisionAnalysisEngineTest {

    private final VisionAnalysisEngine engine = new VisionAnalysisEngine();

    @Test
    void testStatisticalCalculations() {
        VisualFieldTestDto vf = new VisualFieldTestDto(
                "BINOCULAR",
                List.of(
                        new VisualFieldStimulusDto(0.1, 0.1, "haut_droit", new BigDecimal("10.0"), new BigDecimal("3.0"), 100L, 400L, true, false, false, false),
                        new VisualFieldStimulusDto(0.2, 0.2, "haut_droit", new BigDecimal("10.0"), new BigDecimal("3.0"), 100L, 600L, true, false, false, false),
                        new VisualFieldStimulusDto(-0.1, -0.1, "bas_gauche", new BigDecimal("10.0"), new BigDecimal("3.0"), 100L, 500L, true, false, false, false)
                ),
                List.of(),
                new BigDecimal("500.00"),
                new BigDecimal("500.00"),
                new BigDecimal("10000.00"),
                0, 0, 0
        );

        GlareTestDto glare = new GlareTestDto(
                1000L, new BigDecimal("400.0"), new BigDecimal("100.0"), 3,
                List.of(
                        new GlareTrialDto(1, 1000L, new BigDecimal("400.0"), new BigDecimal("12.0"), true),
                        new GlareTrialDto(2, 1000L, new BigDecimal("400.0"), new BigDecimal("14.0"), true),
                        new GlareTrialDto(3, 1000L, new BigDecimal("400.0"), new BigDecimal("16.0"), true)
                ),
                new BigDecimal("14.0"), new BigDecimal("14.0"), new BigDecimal("12.0"), new BigDecimal("16.0")
        );

        List<SnellenTestDto> snellen = List.of(
                new SnellenTestDto("OD", List.of(), 5, 5, 0, new BigDecimal("1200"), new BigDecimal("1.0")),
                new SnellenTestDto("OG", List.of(), 5, 4, 1, new BigDecimal("1300"), new BigDecimal("0.8"))
        );

        VisionAnalysisEngine.VisionAnalysisResult result = engine.analyze(snellen, vf, glare);

        assertNotNull(result);
        assertEquals(new BigDecimal("500.00"), result.getVisualFieldStats().getMean());
        assertEquals(new BigDecimal("14.00"), result.getGlareStats().getMean());
        assertEquals(new BigDecimal("1.0"), result.getAcuityOD());
        assertEquals(new BigDecimal("0.8"), result.getAcuityOG());
        assertEquals(new BigDecimal("0.20"), result.getAsymmetryIndex());
    }
}
