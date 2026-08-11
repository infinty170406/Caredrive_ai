package com.caredrive.screening.domain.engine;

import com.caredrive.screening.api.v1.dto.GlareTestDto;
import com.caredrive.screening.api.v1.dto.GlareTrialDto;
import com.caredrive.screening.api.v1.dto.SnellenLetterAttemptDto;
import com.caredrive.screening.api.v1.dto.SnellenTestDto;
import com.caredrive.screening.api.v1.dto.VisualFieldStimulusDto;
import com.caredrive.screening.api.v1.dto.VisualFieldTestDto;
import lombok.Getter;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;
import java.util.stream.Collectors;

@Component
public class VisionAnalysisEngine {

    @Getter
    public static class StatisticalSummary {
        private final BigDecimal mean;
        private final BigDecimal median;
        private final BigDecimal standardDeviation;
        private final BigDecimal variance;
        private final BigDecimal min;
        private final BigDecimal max;

        public StatisticalSummary(BigDecimal mean, BigDecimal median, BigDecimal standardDeviation, BigDecimal variance, BigDecimal min, BigDecimal max) {
            this.mean = mean;
            this.median = median;
            this.standardDeviation = standardDeviation;
            this.variance = variance;
            this.min = min;
            this.max = max;
        }
    }

    @Getter
    public static class VisionAnalysisResult {
        private final StatisticalSummary visualFieldStats;
        private final StatisticalSummary glareStats;
        private final BigDecimal acuityOD;
        private final BigDecimal acuityOG;
        private final BigDecimal asymmetryIndex;
        private final Map<String, Long> visualFieldQuadrantsSeen;

        public VisionAnalysisResult(StatisticalSummary visualFieldStats, StatisticalSummary glareStats, BigDecimal acuityOD, BigDecimal acuityOG, BigDecimal asymmetryIndex, Map<String, Long> visualFieldQuadrantsSeen) {
            this.visualFieldStats = visualFieldStats;
            this.glareStats = glareStats;
            this.acuityOD = acuityOD;
            this.acuityOG = acuityOG;
            this.asymmetryIndex = asymmetryIndex;
            this.visualFieldQuadrantsSeen = visualFieldQuadrantsSeen;
        }
    }

    public VisionAnalysisResult analyze(List<SnellenTestDto> snellenTests, VisualFieldTestDto visualFieldTest, GlareTestDto glareTest) {
        StatisticalSummary vfStats = calculateVisualFieldStats(visualFieldTest);
        StatisticalSummary glareStats = calculateGlareStats(glareTest);

        BigDecimal acuityOD = extractAcuityForEye(snellenTests, "OD");
        BigDecimal acuityOG = extractAcuityForEye(snellenTests, "OG");
        BigDecimal asymmetry = calculateEyeAsymmetry(acuityOD, acuityOG);

        Map<String, Long> quadrantSummary = calculateQuadrantDistribution(visualFieldTest);

        return new VisionAnalysisResult(vfStats, glareStats, acuityOD, acuityOG, asymmetry, quadrantSummary);
    }

    public StatisticalSummary calculateVisualFieldStats(VisualFieldTestDto vfTest) {
        if (vfTest == null || vfTest.stimuli() == null || vfTest.stimuli().isEmpty()) {
            return new StatisticalSummary(BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO);
        }

        List<Double> responseTimes = vfTest.stimuli().stream()
                .filter(VisualFieldStimulusDto::isSeen)
                .map(s -> s.responseTimeMs() != null ? s.responseTimeMs().doubleValue() : 0.0)
                .filter(t -> t > 0)
                .collect(Collectors.toList());

        return computeStats(responseTimes);
    }

    public StatisticalSummary calculateGlareStats(GlareTestDto glareTest) {
        if (glareTest == null || glareTest.trials() == null || glareTest.trials().isEmpty()) {
            return new StatisticalSummary(BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO);
        }

        List<Double> recoveryTimes = glareTest.trials().stream()
                .map(GlareTrialDto::recoveryTimeSeconds)
                .filter(Objects::nonNull)
                .map(BigDecimal::doubleValue)
                .collect(Collectors.toList());

        return computeStats(recoveryTimes);
    }

    private StatisticalSummary computeStats(List<Double> values) {
        if (values.isEmpty()) {
            return new StatisticalSummary(BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO);
        }

        double sum = 0.0;
        double min = Double.MAX_VALUE;
        double max = Double.MIN_VALUE;

        for (double v : values) {
            sum += v;
            if (v < min) min = v;
            if (v > max) max = v;
        }

        double mean = sum / values.size();

        // Median
        List<Double> sorted = new ArrayList<>(values);
        Collections.sort(sorted);
        double median;
        int size = sorted.size();
        if (size % 2 == 0) {
            median = (sorted.get(size / 2 - 1) + sorted.get(size / 2)) / 2.0;
        } else {
            median = sorted.get(size / 2);
        }

        // Variance & Standard Deviation
        double sumSqDiff = 0.0;
        for (double v : values) {
            sumSqDiff += Math.pow(v - mean, 2);
        }
        double variance = sumSqDiff / values.size();
        double stdDev = Math.sqrt(variance);

        return new StatisticalSummary(
                toBD(mean),
                toBD(median),
                toBD(stdDev),
                toBD(variance),
                toBD(min),
                toBD(max)
        );
    }

    public BigDecimal extractAcuityForEye(List<SnellenTestDto> snellenTests, String eye) {
        if (snellenTests == null) return BigDecimal.ZERO;

        return snellenTests.stream()
                .filter(t -> eye.equalsIgnoreCase(t.eyeTested()))
                .map(SnellenTestDto::finalAcuityFraction)
                .filter(Objects::nonNull)
                .findFirst()
                .orElse(BigDecimal.ZERO);
    }

    public BigDecimal calculateEyeAsymmetry(BigDecimal acuityOD, BigDecimal acuityOG) {
        if (acuityOD == null || acuityOG == null) return BigDecimal.ZERO;
        double od = acuityOD.doubleValue();
        double og = acuityOG.doubleValue();
        double diff = Math.abs(od - og);
        return toBD(diff);
    }

    private Map<String, Long> calculateQuadrantDistribution(VisualFieldTestDto vfTest) {
        if (vfTest == null || vfTest.stimuli() == null) return Map.of();

        return vfTest.stimuli().stream()
                .filter(VisualFieldStimulusDto::isSeen)
                .collect(Collectors.groupingBy(
                        s -> s.quadrant() != null ? s.quadrant() : "UNKNOWN",
                        Collectors.counting()
                ));
    }

    private BigDecimal toBD(double val) {
        return BigDecimal.valueOf(val).setScale(2, RoundingMode.HALF_UP);
    }
}
