# Correctifs micro et explication patient

## Changements appliqués

- Capture audio réelle avec le package `record` au lieu d'une animation simulée.
- Fichier WAV mono 16 kHz créé dans le dossier temporaire de l'application.
- Amplitude du microphone réelle pour le visualiseur.
- Refus sécurisé lorsque la permission micro ne peut pas être déterminée.
- Permissions microphone et reconnaissance vocale ajoutées pour iOS.
- Autorisation d'entrée audio ajoutée pour macOS.
- Écoute des lettres limitée à un résultat final, avec la confiance réelle du moteur.
- Mode `confirmation`, durée d'écoute plus courte et invalidation des anciens callbacks.
- Identifiant aléatoire unique pour chaque examen.
- Sauvegarde de la session terminée avant le chargement de son explication.
- Correction des champs de sérialisation du rapport (`clinicalSynthesis`,
  `scoreExplanation`, recommandations sous forme de texte ou de liste).
- Explication patient déterministe, limitée aux mesures réellement enregistrées.
- Suppression des causalités médicales, prescriptions et statistiques non mesurées.
- Un ancien texte Firestore n'est plus réutilisé pour expliquer une nouvelle session.

## Avant compilation

Exécuter :

```bash
flutter pub get
flutter analyze
flutter test
```

Le fichier `pubspec.lock` sera actualisé par `flutter pub get` pour intégrer le
package `record` ajouté au projet.

## Configuration de la transcription longue

La clé d'un fournisseur IA ne doit jamais être incluse dans l'application.
Configurez un endpoint backend authentifié pour la transcription. Sans endpoint,
le service retourne explicitement une erreur au lieu de fabriquer un résultat.
