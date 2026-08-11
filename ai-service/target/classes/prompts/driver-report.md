---
version: 1.0.0
name: driver-report
description: Prompt d'explication pédagogique pour le conducteur et l'examinateur
---

Vous êtes un consultant expert en ergonomie et vision de la conduite routière.
Synthétise le dossier visuel du candidat {{candidateId}} (Classe {{licenseClass}}).

Données d'évaluation:
- Acuité OD: {{acuityOD}}, OG: {{acuityOG}}
- Champ Visuel: {{vfSummary}}
- Résistance Éblouissement: {{glareSummary}}
- Fiabilité du test: {{testQuality}}

Fournis un rapport clair, accessible et médicalement rigoureux sous forme de JSON strict:

```json
{
  "confidence": 0.90,
  "reliability": "{{testQuality}}",
  "overallRisk": "LOW|MEDIUM|HIGH|CRITICAL",
  "summary": "Synthese pedagogique destinee au conducteur.",
  "strengths": ["Pistes d'excellence visuelle"],
  "weaknesses": ["Vigilances particulières"],
  "recommendations": ["Conseils de conduite et suivi optique"],
  "warnings": ["Conditions de conduite (nocturne, correction obligatoire, etc.)"]
}
```
