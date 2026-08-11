package com.caredrive.screening.domain.engine;

import com.caredrive.screening.api.v1.dto.ReliabilityInformationDto;
import com.caredrive.screening.api.v1.dto.VisualFieldTestDto;
import lombok.Getter;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;

@Component
public class ReliabilityEngine {

    public enum ReliabilityLevel {
        EXCELLENT,
        GOOD,
        QUESTIONABLE,
        POOR
    }

    @Getter
    public static class ReliabilityResult {
        private final ReliabilityLevel level;
        private final int falsePositives;
        private final int falseNegatives;
        private final int fixationLosses;
        private final BigDecimal fixationLossRate;
        private final BigDecimal attentionScore;

        public ReliabilityResult(ReliabilityLevel level, int falsePositives, int falseNegatives, int fixationLosses, BigDecimal fixationLossRate, BigDecimal attentionScore) {
            this.level = level;
            this.falsePositives = falsePositives;
            this.falseNegatives = falseNegatives;
            this.fixationLosses = fixationLosses;
            this.fixationLossRate = fixationLossRate;
            this.attentionScore = attentionScore;
        }
    }

    public ReliabilityResult evaluateReliability(ReliabilityInformationDto reliabilityInfo, VisualFieldTestDto vfTest) {
        int fp = reliabilityInfo != null && reliabilityInfo.totalFalsePositives() != null
                ? reliabilityInfo.totalFalsePositives()
                : (vfTest != null && vfTest.falsePositivesCount() != null ? vfTest.falsePositivesCount() : 0);

        int fn = reliabilityInfo != null && reliabilityInfo.totalFalseNegatives() != null
                ? reliabilityInfo.totalFalseNegatives()
                : (vfTest != null && vfTest.falseNegativesCount() != null ? vfTest.falseNegativesCount() : 0);

        int fl = vfTest != null && vfTest.fixationLossesCount() != null ? vfTest.fixationLossesCount() : 0;

        BigDecimal fixationRate = reliabilityInfo != null && reliabilityInfo.fixationLossRate() != null
                ? reliabilityInfo.fixationLossRate()
                : BigDecimal.valueOf(fl * 10.0).setScale(2, RoundingMode.HALF_UP);

        BigDecimal attention = reliabilityInfo != null && reliabilityInfo.attentionScore() != null
                ? reliabilityInfo.attentionScore()
                : BigDecimal.valueOf(Math.max(0, 100 - (fp * 10 + fn * 10 + fl * 15))).setScale(2, RoundingMode.HALF_UP);

        ReliabilityLevel level;
        if (fp <= 1 && fn <= 1 && fl <= 1 && attention.doubleValue() >= 85.0) {
            level = ReliabilityLevel.EXCELLENT;
        } else if (fp <= 3 && fn <= 3 && fl <= 3 && attention.doubleValue() >= 70.0) {
            level = ReliabilityLevel.GOOD;
        } else if (fp <= 5 || fn <= 5 || fl <= 5 || attention.doubleValue() >= 50.0) {
            level = ReliabilityLevel.QUESTIONABLE;
        } else {
            level = ReliabilityLevel.POOR;
        }

        return new ReliabilityResult(level, fp, fn, fl, fixationRate, attention);
    }
}
