import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr')
  ];

  /// No description provided for @monProfilMedical.
  ///
  /// In fr, this message translates to:
  /// **'Mon Profil Médical'**
  String get monProfilMedical;

  /// No description provided for @fatigueVisuelleCff.
  ///
  /// In fr, this message translates to:
  /// **'Fatigue Visuelle (CFF)'**
  String get fatigueVisuelleCff;

  /// No description provided for @certificationPostEffortValidee.
  ///
  /// In fr, this message translates to:
  /// **'Certification Post-Effort Validée'**
  String get certificationPostEffortValidee;

  /// No description provided for @analyseMedicaleClinique.
  ///
  /// In fr, this message translates to:
  /// **'Analyse Médicale Clinique'**
  String get analyseMedicaleClinique;

  /// No description provided for @verificationEMailRequise.
  ///
  /// In fr, this message translates to:
  /// **'Vérification E-mail Requise'**
  String get verificationEMailRequise;

  /// No description provided for @quelleCouleurVoyezVous.
  ///
  /// In fr, this message translates to:
  /// **'Quelle couleur voyez-vous ?'**
  String get quelleCouleurVoyezVous;

  /// No description provided for @votreTableauDeBordMedical.
  ///
  /// In fr, this message translates to:
  /// **'Votre Tableau de Bord Médical'**
  String get votreTableauDeBordMedical;

  /// No description provided for @historiqueDesDepistagesVisuels.
  ///
  /// In fr, this message translates to:
  /// **'Historique des Dépistages Visuels'**
  String get historiqueDesDepistagesVisuels;

  /// No description provided for @bienvenueSurCaredriveIa.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur CareDrive IA'**
  String get bienvenueSurCaredriveIa;

  /// No description provided for @indiceDeFatigueVisuelleVocaleVfi.
  ///
  /// In fr, this message translates to:
  /// **'Indice de Fatigue Visuelle & Vocale (VFI)'**
  String get indiceDeFatigueVisuelleVocaleVfi;

  /// No description provided for @tailleParinaud2.
  ///
  /// In fr, this message translates to:
  /// **'Taille Parinaud 2'**
  String get tailleParinaud2;

  /// No description provided for @caredriveIa.
  ///
  /// In fr, this message translates to:
  /// **'CAREDRIVE IA'**
  String get caredriveIa;

  /// No description provided for @systemeIaCaredriveVfi.
  ///
  /// In fr, this message translates to:
  /// **'Système IA CareDrive VFI'**
  String get systemeIaCaredriveVfi;

  /// No description provided for @securiteConfidentialite.
  ///
  /// In fr, this message translates to:
  /// **'Securité & Confidentialité'**
  String get securiteConfidentialite;

  /// No description provided for @gestionDesAutorisations.
  ///
  /// In fr, this message translates to:
  /// **'Gestion des Autorisations'**
  String get gestionDesAutorisations;

  /// No description provided for @appuyezSurUneLettrePourDeclencherLeScan.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur une lettre pour déclencher le scan IA :'**
  String get appuyezSurUneLettrePourDeclencherLeScan;

  /// No description provided for @intelligenceArtificielleSanteVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Intelligence Artificielle & Santé Visuelle'**
  String get intelligenceArtificielleSanteVisuelle;

  /// No description provided for @controleCameraAntiTricheActif.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle Caméra Anti-Triche : ACTIF'**
  String get controleCameraAntiTricheActif;

  /// No description provided for @champsObligatoiresDonneesChiffreesDeBoutEnBout.
  ///
  /// In fr, this message translates to:
  /// **'* Champs obligatoires. Données chiffrées de bout en bout (AES-256).'**
  String get champsObligatoiresDonneesChiffreesDeBoutEnBout;

  /// No description provided for @analyseIaCliniqueDeFatigue.
  ///
  /// In fr, this message translates to:
  /// **'Analyse IA Clinique de Fatigue'**
  String get analyseIaCliniqueDeFatigue;

  /// No description provided for @trouverUnMedecin.
  ///
  /// In fr, this message translates to:
  /// **'Trouver un médecin'**
  String get trouverUnMedecin;

  /// No description provided for @generationDeLaCarteDeSensibiliteEtAnalyse.
  ///
  /// In fr, this message translates to:
  /// **'Génération de la carte de sensibilité et analyse des temps de réaction.'**
  String get generationDeLaCarteDeSensibiliteEtAnalyse;

  /// No description provided for @plusDe5HeuresSeSontEcouleesDepuis.
  ///
  /// In fr, this message translates to:
  /// **'Plus de 5 heures se sont écoulées depuis votre dernier test. Évaluez votre dégradation visuelle (CFF, Contraste, Vitesse de lecture).'**
  String get plusDe5HeuresSeSontEcouleesDepuis;

  /// No description provided for @les10EtapesDuDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Les 10 Étapes du Dépistage'**
  String get les10EtapesDuDepistage;

  /// No description provided for @leServiceDeReconnaissanceVocaleGoogleRecognitionserviceEst.
  ///
  /// In fr, this message translates to:
  /// **'Le service de reconnaissance vocale Google (RecognitionService) est absent ou nécessite une mise à jour sur cet appareil. Utilisez le clavier visuel ci-dessous.'**
  String get leServiceDeReconnaissanceVocaleGoogleRecognitionserviceEst;

  /// No description provided for @ilUniqueMonophtalmie.
  ///
  /// In fr, this message translates to:
  /// **'Œil unique (monophtalmie)'**
  String get ilUniqueMonophtalmie;

  /// No description provided for @commentUtiliserLeDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Comment utiliser le dépistage'**
  String get commentUtiliserLeDepistage;

  /// No description provided for @veuillezRemplirTousLesChampsObligatoires.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez remplir tous les champs obligatoires (*)'**
  String get veuillezRemplirTousLesChampsObligatoires;

  /// No description provided for @touchezUnBadgeCertifiePourConsulterLaNorme.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un badge certifié pour consulter la norme :'**
  String get touchezUnBadgeCertifiePourConsulterLaNorme;

  /// No description provided for @visionDesCouleurs.
  ///
  /// In fr, this message translates to:
  /// **'Vision des couleurs'**
  String get visionDesCouleurs;

  /// No description provided for @calibrationOculaireSuiviDuRegard.
  ///
  /// In fr, this message translates to:
  /// **'Calibration Oculaire (Suivi du Regard)'**
  String get calibrationOculaireSuiviDuRegard;

  /// No description provided for @calculDeLaRecuperationMaculaire.
  ///
  /// In fr, this message translates to:
  /// **'Calcul de la récupération maculaire...'**
  String get calculDeLaRecuperationMaculaire;

  /// No description provided for @phase12EnregistrezVotreVoixAVoix.
  ///
  /// In fr, this message translates to:
  /// **'Phase 1/2 : Enregistrez votre voix à voix haute. Whisper analysera votre transcription audio et la comparera mot à mot avec le texte affiché.'**
  String get phase12EnregistrezVotreVoixAVoix;

  /// No description provided for @enregistrementDuConducteur.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement du conducteur'**
  String get enregistrementDuConducteur;

  /// No description provided for @contrasteLandolt.
  ///
  /// In fr, this message translates to:
  /// **'Contraste & Landolt'**
  String get contrasteLandolt;

  /// No description provided for @parametres.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get parametres;

  /// No description provided for @retourAuTableauDeBord.
  ///
  /// In fr, this message translates to:
  /// **'Retour au Tableau de Bord'**
  String get retourAuTableauDeBord;

  /// No description provided for @comparaisonMotAMotEcranVsVoice.
  ///
  /// In fr, this message translates to:
  /// **'Comparaison mot à mot (Écran vs Voice) :'**
  String get comparaisonMotAMotEcranVsVoice;

  /// No description provided for @t_50Cm.
  ///
  /// In fr, this message translates to:
  /// **'5.0 cm'**
  String get t_50Cm;

  /// No description provided for @identiteIamValidee.
  ///
  /// In fr, this message translates to:
  /// **'Identité IAM Validée'**
  String get identiteIamValidee;

  /// No description provided for @consentementLegal.
  ///
  /// In fr, this message translates to:
  /// **'Consentement légal'**
  String get consentementLegal;

  /// No description provided for @creerUnProfil.
  ///
  /// In fr, this message translates to:
  /// **'Créer un Profil'**
  String get creerUnProfil;

  /// No description provided for @vousMaitrisezMaintenantLeFonctionnementDeCaredriveIa.
  ///
  /// In fr, this message translates to:
  /// **'Vous maîtrisez maintenant le fonctionnement de CareDrive IA. Choisissez votre prochaine étape :'**
  String get vousMaitrisezMaintenantLeFonctionnementDeCaredriveIa;

  /// No description provided for @sexe.
  ///
  /// In fr, this message translates to:
  /// **'Sexe *'**
  String get sexe;

  /// No description provided for @testDeFatigueVisuelleDisponible.
  ///
  /// In fr, this message translates to:
  /// **'Test de Fatigue Visuelle Disponible'**
  String get testDeFatigueVisuelleDisponible;

  /// No description provided for @seDeconnecterDuCompte.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter du compte'**
  String get seDeconnecterDuCompte;

  /// No description provided for @attestationsCertificats.
  ///
  /// In fr, this message translates to:
  /// **'Attestations & Certificats'**
  String get attestationsCertificats;

  /// No description provided for @cartographieDuChampVisuelMrf.
  ///
  /// In fr, this message translates to:
  /// **'Cartographie du Champ Visuel (MRF)'**
  String get cartographieDuChampVisuelMrf;

  /// No description provided for @ouSelectionnezLaLettre.
  ///
  /// In fr, this message translates to:
  /// **'Ou sélectionnez la lettre :'**
  String get ouSelectionnezLaLettre;

  /// No description provided for @accederAuTableauDeBord.
  ///
  /// In fr, this message translates to:
  /// **'Accéder au Tableau de Bord'**
  String get accederAuTableauDeBord;

  /// No description provided for @fatigueVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Fatigue Visuelle'**
  String get fatigueVisuelle;

  /// No description provided for @leProfilLesReglagesEtToutesLesSessions.
  ///
  /// In fr, this message translates to:
  /// **'Le profil, les réglages et toutes les sessions de dépistage seront supprimés de cet appareil. Cette action est irréversible.'**
  String get leProfilLesReglagesEtToutesLesSessions;

  /// No description provided for @signatureNumeriqueValidee.
  ///
  /// In fr, this message translates to:
  /// **'Signature Numérique Validée'**
  String get signatureNumeriqueValidee;

  /// No description provided for @transcriptionBruteParWhisper.
  ///
  /// In fr, this message translates to:
  /// **'Transcription brute par Whisper :'**
  String get transcriptionBruteParWhisper;

  /// No description provided for @passer.
  ///
  /// In fr, this message translates to:
  /// **'Passer'**
  String get passer;

  /// No description provided for @nouveauConducteur.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau conducteur ? '**
  String get nouveauConducteur;

  /// No description provided for @detailDesEpreuves.
  ///
  /// In fr, this message translates to:
  /// **'Détail des Épreuves :'**
  String get detailDesEpreuves;

  /// No description provided for @identification.
  ///
  /// In fr, this message translates to:
  /// **'Identification'**
  String get identification;

  /// No description provided for @monProfilConducteur.
  ///
  /// In fr, this message translates to:
  /// **'Mon Profil Conducteur'**
  String get monProfilConducteur;

  /// No description provided for @fermer.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get fermer;

  /// No description provided for @analyseCliniqueDuTempsDeRecuperationTr.
  ///
  /// In fr, this message translates to:
  /// **'Analyse clinique du temps de récupération (TR).'**
  String get analyseCliniqueDuTempsDeRecuperationTr;

  /// No description provided for @aucunExamenEffectue.
  ///
  /// In fr, this message translates to:
  /// **'Aucun examen effectué'**
  String get aucunExamenEffectue;

  /// No description provided for @dossierMedicalIdentite.
  ///
  /// In fr, this message translates to:
  /// **'Dossier Médical & Identité'**
  String get dossierMedicalIdentite;

  /// No description provided for @portDeVerresCorrecteurs.
  ///
  /// In fr, this message translates to:
  /// **'Port de verres correcteurs'**
  String get portDeVerresCorrecteurs;

  /// No description provided for @consentementEnregistre.
  ///
  /// In fr, this message translates to:
  /// **'Consentement enregistré'**
  String get consentementEnregistre;

  /// No description provided for @recapAnalyseIa.
  ///
  /// In fr, this message translates to:
  /// **'Récap & Analyse IA'**
  String get recapAnalyseIa;

  /// No description provided for @comprisCommencerLeTest.
  ///
  /// In fr, this message translates to:
  /// **'Compris — Commencer le test'**
  String get comprisCommencerLeTest;

  /// No description provided for @attestationPdf.
  ///
  /// In fr, this message translates to:
  /// **'Attestation PDF'**
  String get attestationPdf;

  /// No description provided for @bienvenueSurCaredriveAi.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur CareDrive-AI'**
  String get bienvenueSurCaredriveAi;

  /// No description provided for @agentDepisteurHabilite.
  ///
  /// In fr, this message translates to:
  /// **'Agent Dépisteur Habilité'**
  String get agentDepisteurHabilite;

  /// No description provided for @ouAvecVotreEMail.
  ///
  /// In fr, this message translates to:
  /// **'ou avec votre e-mail'**
  String get ouAvecVotreEMail;

  /// No description provided for @ouiJeVois.
  ///
  /// In fr, this message translates to:
  /// **'Oui, je vois'**
  String get ouiJeVois;

  /// No description provided for @jeVois.
  ///
  /// In fr, this message translates to:
  /// **'JE VOIS'**
  String get jeVois;

  /// No description provided for @fiabiliteSuffisante.
  ///
  /// In fr, this message translates to:
  /// **'Fiabilité suffisante'**
  String get fiabiliteSuffisante;

  /// No description provided for @fiabilitePrudence.
  ///
  /// In fr, this message translates to:
  /// **'Fiabilité à interpréter avec prudence'**
  String get fiabilitePrudence;

  /// No description provided for @testARefaire.
  ///
  /// In fr, this message translates to:
  /// **'Test à refaire'**
  String get testARefaire;

  /// No description provided for @resultatVisuel.
  ///
  /// In fr, this message translates to:
  /// **'Résultat visuel'**
  String get resultatVisuel;

  /// No description provided for @fiabiliteDuTest.
  ///
  /// In fr, this message translates to:
  /// **'Fiabilité du test'**
  String get fiabiliteDuTest;

  /// No description provided for @directionHaut.
  ///
  /// In fr, this message translates to:
  /// **'HAUT'**
  String get directionHaut;

  /// No description provided for @directionBas.
  ///
  /// In fr, this message translates to:
  /// **'BAS'**
  String get directionBas;

  /// No description provided for @directionGauche.
  ///
  /// In fr, this message translates to:
  /// **'GAUCHE'**
  String get directionGauche;

  /// No description provided for @directionDroite.
  ///
  /// In fr, this message translates to:
  /// **'DROITE'**
  String get directionDroite;

  /// No description provided for @indiquezOrientationE.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez l\'orientation du E :'**
  String get indiquezOrientationE;

  /// No description provided for @testOeilDroitTermine.
  ///
  /// In fr, this message translates to:
  /// **'Test de l\'œil droit terminé'**
  String get testOeilDroitTermine;

  /// No description provided for @transitionConsigneOeilGauche.
  ///
  /// In fr, this message translates to:
  /// **'Maintenant, couvrez l\'œil droit et découvrez l\'œil gauche.'**
  String get transitionConsigneOeilGauche;

  /// No description provided for @jeSuisPretOeilGauche.
  ///
  /// In fr, this message translates to:
  /// **'Je suis prêt — Démarrer l\'œil gauche'**
  String get jeSuisPretOeilGauche;

  /// No description provided for @scoreOeilDroitEnregistre.
  ///
  /// In fr, this message translates to:
  /// **'Score Œil Droit : {score} / 10 (enregistré)'**
  String scoreOeilDroitEnregistre(int score);

  /// No description provided for @continuerAvecGoogle.
  ///
  /// In fr, this message translates to:
  /// **'Continuer avec Google'**
  String get continuerAvecGoogle;

  /// No description provided for @touchezChaqueGarantiesDeSecuriteCiDessousPour.
  ///
  /// In fr, this message translates to:
  /// **'Touchez chaque garanties de sécurité ci-dessous pour voir son fonctionnement :'**
  String get touchezChaqueGarantiesDeSecuriteCiDessousPour;

  /// No description provided for @exigencesDuMotDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Exigences du mot de passe :'**
  String get exigencesDuMotDePasse;

  /// No description provided for @optimisationIa.
  ///
  /// In fr, this message translates to:
  /// **'Optimisation IA'**
  String get optimisationIa;

  /// No description provided for @visionDePresP2.
  ///
  /// In fr, this message translates to:
  /// **'Vision de près (P2)'**
  String get visionDePresP2;

  /// No description provided for @gestionnaireDeSynchronisationHorsLigne.
  ///
  /// In fr, this message translates to:
  /// **'Gestionnaire de Synchronisation Hors-Ligne'**
  String get gestionnaireDeSynchronisationHorsLigne;

  /// No description provided for @syntheseDesEvaluationsIa.
  ///
  /// In fr, this message translates to:
  /// **'Synthèse des Évaluations IA'**
  String get syntheseDesEvaluationsIa;

  /// No description provided for @formatDeDateInvalideUtilisezLeFormatJj.
  ///
  /// In fr, this message translates to:
  /// **'Format de date invalide. Utilisez le format JJ/MM/AAAA'**
  String get formatDeDateInvalideUtilisezLeFormatJj;

  /// No description provided for @toutesLesDonneesNominativesLesEnregistrementsVocaux.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les données nominatives, les enregistrements vocaux transitoires et les scores d\'aptitude sont chiffrés (AES-256). Les flux vidéo bruts du visage ne quittent jamais la mémoire vive de l\'appareil. L\'accès est réservé aux médecins agréés et aux autorités ministérielles compétentes (Loi n° 2024/017).'**
  String get toutesLesDonneesNominativesLesEnregistrementsVocaux;

  /// No description provided for @illisible.
  ///
  /// In fr, this message translates to:
  /// **'Illisible'**
  String get illisible;

  /// No description provided for @pretDemarrerLaSequence.
  ///
  /// In fr, this message translates to:
  /// **'Prêt — Démarrer la séquence'**
  String get pretDemarrerLaSequence;

  /// No description provided for @verdictReglementaire.
  ///
  /// In fr, this message translates to:
  /// **'Verdict réglementaire'**
  String get verdictReglementaire;

  /// No description provided for @securiteDesDonnees.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité des données'**
  String get securiteDesDonnees;

  /// No description provided for @annuler.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get annuler;

  /// No description provided for @lancerUnExamen.
  ///
  /// In fr, this message translates to:
  /// **'Lancer un Examen'**
  String get lancerUnExamen;

  /// No description provided for @simulationActivee5HeuresEcouleesLeTestDe.
  ///
  /// In fr, this message translates to:
  /// **'Simulation activée : 5 heures écoulées. Le test de fatigue est prêt sur le Dashboard.'**
  String get simulationActivee5HeuresEcouleesLeTestDe;

  /// No description provided for @evaluationVisuelleMedicaleDuPermis.
  ///
  /// In fr, this message translates to:
  /// **'ÉVALUATION VISUELLE & MÉDICALE DU PERMIS'**
  String get evaluationVisuelleMedicaleDuPermis;

  /// No description provided for @modeleDeRegardInitialise.
  ///
  /// In fr, this message translates to:
  /// **'Modèle de Regard Initialisé'**
  String get modeleDeRegardInitialise;

  /// No description provided for @retirerMonConsentement.
  ///
  /// In fr, this message translates to:
  /// **'Retirer mon consentement'**
  String get retirerMonConsentement;

  /// No description provided for @caredriveAi.
  ///
  /// In fr, this message translates to:
  /// **'CareDrive-AI'**
  String get caredriveAi;

  /// No description provided for @normeP2AddOdg.
  ///
  /// In fr, this message translates to:
  /// **'Norme P2 (ADD ODG)'**
  String get normeP2AddOdg;

  /// No description provided for @effacerLesDonneesLocales.
  ///
  /// In fr, this message translates to:
  /// **'Effacer les données locales'**
  String get effacerLesDonneesLocales;

  /// No description provided for @continuer.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get continuer;

  /// No description provided for @fixezLaCroixRougeCentrale.
  ///
  /// In fr, this message translates to:
  /// **'FIXEZ LA CROIX ROUGE CENTRALE'**
  String get fixezLaCroixRougeCentrale;

  /// No description provided for @effacer.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get effacer;

  /// No description provided for @retourAuTableauDeBord1.
  ///
  /// In fr, this message translates to:
  /// **'Retour au tableau de bord'**
  String get retourAuTableauDeBord1;

  /// No description provided for @chargementDuModuleIa.
  ///
  /// In fr, this message translates to:
  /// **'Chargement du module IA...'**
  String get chargementDuModuleIa;

  /// No description provided for @deconnecter.
  ///
  /// In fr, this message translates to:
  /// **'Déconnecter'**
  String get deconnecter;

  /// No description provided for @ajusterLaDistance.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster la distance :'**
  String get ajusterLaDistance;

  /// No description provided for @cochezSiLeConducteurPorteHabituellementDesLunettes.
  ///
  /// In fr, this message translates to:
  /// **'Cochez si le conducteur porte habituellement des lunettes ou lentilles'**
  String get cochezSiLeConducteurPorteHabituellementDesLunettes;

  /// No description provided for @etalonnageResolutionEcranPpi.
  ///
  /// In fr, this message translates to:
  /// **'Étalonnage Résolution Écran (PPI)'**
  String get etalonnageResolutionEcranPpi;

  /// No description provided for @aucunProfilConducteurTrouve.
  ///
  /// In fr, this message translates to:
  /// **'Aucun profil conducteur trouvé'**
  String get aucunProfilConducteurTrouve;

  /// No description provided for @attestation.
  ///
  /// In fr, this message translates to:
  /// **'Attestation'**
  String get attestation;

  /// No description provided for @caredriveAdapteAutomatiquementLaSensibiliteDesTestsVisuels.
  ///
  /// In fr, this message translates to:
  /// **'CareDrive adapte automatiquement la sensibilité des tests visuels en fonction de votre âge pour garantir des résultats précis.'**
  String get caredriveAdapteAutomatiquementLaSensibiliteDesTestsVisuels;

  /// No description provided for @cochezChaqueConditionPourVerifierSiVotreEspace.
  ///
  /// In fr, this message translates to:
  /// **'Cochez chaque condition pour vérifier si votre espace est prêt pour le test :'**
  String get cochezChaqueConditionPourVerifierSiVotreEspace;

  /// No description provided for @profession.
  ///
  /// In fr, this message translates to:
  /// **'Profession *'**
  String get profession;

  /// No description provided for @connexionEspaceConducteur.
  ///
  /// In fr, this message translates to:
  /// **'Connexion Espace Conducteur'**
  String get connexionEspaceConducteur;

  /// No description provided for @demoIaInteractive.
  ///
  /// In fr, this message translates to:
  /// **'Démo IA Interactive'**
  String get demoIaInteractive;

  /// No description provided for @aucunProfilEnregistreSurCetAppareil.
  ///
  /// In fr, this message translates to:
  /// **'Aucun profil enregistré sur cet appareil'**
  String get aucunProfilEnregistreSurCetAppareil;

  /// No description provided for @leProfilSeraSupprimeDeCetAppareilVoulez.
  ///
  /// In fr, this message translates to:
  /// **'Le profil sera supprimé de cet appareil. Voulez-vous continuer ?'**
  String get leProfilSeraSupprimeDeCetAppareilVoulez;

  /// No description provided for @creer.
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get creer;

  /// No description provided for @vosDonneesSontProtegees.
  ///
  /// In fr, this message translates to:
  /// **'Vos données sont protégées'**
  String get vosDonneesSontProtegees;

  /// No description provided for @suiviDeFatigueVisuelle5h.
  ///
  /// In fr, this message translates to:
  /// **'Suivi de Fatigue Visuelle (5H)'**
  String get suiviDeFatigueVisuelle5h;

  /// No description provided for @modifier.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get modifier;

  /// No description provided for @lancerLeTestDeFatigue.
  ///
  /// In fr, this message translates to:
  /// **'Lancer le Test de Fatigue'**
  String get lancerLeTestDeFatigue;

  /// No description provided for @caredriveIa1.
  ///
  /// In fr, this message translates to:
  /// **'CareDrive IA'**
  String get caredriveIa1;

  /// No description provided for @protocoleTriEpreuveCffContrasteLandoltVitesseDe.
  ///
  /// In fr, this message translates to:
  /// **'Protocole Tri-Épreuve (CFF + Contraste Landolt + Vitesse de Lecture)'**
  String get protocoleTriEpreuveCffContrasteLandoltVitesseDe;

  /// No description provided for @erreurDeTestDeConnectivite.
  ///
  /// In fr, this message translates to:
  /// **'Erreur de test de connectivité'**
  String get erreurDeTestDeConnectivite;

  /// No description provided for @leTestEstEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Le test est en cours...'**
  String get leTestEstEnCours;

  /// No description provided for @jeRefuse.
  ///
  /// In fr, this message translates to:
  /// **'Je refuse'**
  String get jeRefuse;

  /// No description provided for @ministereDesTransportsMinistereDeLaSantePublique.
  ///
  /// In fr, this message translates to:
  /// **'MINISTÈRE DES TRANSPORTS / MINISTÈRE DE LA SANTÉ PUBLIQUE'**
  String get ministereDesTransportsMinistereDeLaSantePublique;

  /// No description provided for @explorezLesElementsPrincipauxDuTableauDeBord.
  ///
  /// In fr, this message translates to:
  /// **'Explorez les éléments principaux du tableau de bord en touchant les cartes :'**
  String get explorezLesElementsPrincipauxDuTableauDeBord;

  /// No description provided for @testReglementaire.
  ///
  /// In fr, this message translates to:
  /// **'Test Réglementaire'**
  String get testReglementaire;

  /// No description provided for @attestationDeFatigueGenereeEnPdfAvecSucces.
  ///
  /// In fr, this message translates to:
  /// **'Attestation de Fatigue générée en PDF avec succès.'**
  String get attestationDeFatigueGenereeEnPdfAvecSucces;

  /// No description provided for @caredriveAiClinicalServicesFatigueScreeningModule.
  ///
  /// In fr, this message translates to:
  /// **'CAREDRIVE-AI CLINICAL SERVICES — FATIGUE SCREENING MODULE'**
  String get caredriveAiClinicalServicesFatigueScreeningModule;

  /// No description provided for @lesReperesCorneensEtPupillairesSontCalibresPour.
  ///
  /// In fr, this message translates to:
  /// **'Les repères cornéens et pupillaires sont calibrés pour la session.'**
  String get lesReperesCorneensEtPupillairesSontCalibresPour;

  /// No description provided for @selectionnezLeProtocoleAEffectuer.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez le protocole à effectuer'**
  String get selectionnezLeProtocoleAEffectuer;

  /// No description provided for @observezLeDisqueCiDessousDesQueLa.
  ///
  /// In fr, this message translates to:
  /// **'Observez le disque ci-dessous. Dès que la lumière cesse de paraître fixe et commence à CLIGNOTER, appuyez immédiatement sur le bouton.'**
  String get observezLeDisqueCiDessousDesQueLa;

  /// No description provided for @jeLisLeTexte.
  ///
  /// In fr, this message translates to:
  /// **'Je lis le texte'**
  String get jeLisLeTexte;

  /// No description provided for @seDeconnecter.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get seDeconnecter;

  /// No description provided for @monHistorique.
  ///
  /// In fr, this message translates to:
  /// **'Mon Historique'**
  String get monHistorique;

  /// No description provided for @conformementALaLoiN2024017Du.
  ///
  /// In fr, this message translates to:
  /// **'Conformément à la Loi n° 2024/017 du 23 décembre 2024 relative à la protection des données à caractère personnel au Cameroun.'**
  String get conformementALaLoiN2024017Du;

  /// No description provided for @accesAuMicrophoneRequisPourEnregistrerLaVoix.
  ///
  /// In fr, this message translates to:
  /// **'Accès au microphone requis pour enregistrer la voix.'**
  String get accesAuMicrophoneRequisPourEnregistrerLaVoix;

  /// No description provided for @visionIntelligenteIa.
  ///
  /// In fr, this message translates to:
  /// **'VISION INTELLIGENTE IA'**
  String get visionIntelligenteIa;

  /// No description provided for @evaluationVisuelleAssisteeParIa.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation Visuelle\nAssistée par IA'**
  String get evaluationVisuelleAssisteeParIa;

  /// No description provided for @evaluezAvecPrecisionVotreAcuiteVisuelleDeLoin.
  ///
  /// In fr, this message translates to:
  /// **'Évaluez avec précision votre acuité visuelle de loin et de près grâce à nos algorithmes d\'IA médicale spécialisée pour les conducteurs.'**
  String get evaluezAvecPrecisionVotreAcuiteVisuelleDeLoin;

  /// No description provided for @t_7TestsCertifies.
  ///
  /// In fr, this message translates to:
  /// **'7 Tests Certifiés'**
  String get t_7TestsCertifies;

  /// No description provided for @protocoleMedicalPermisDeConduire.
  ///
  /// In fr, this message translates to:
  /// **'Protocole Médical\nPermis de Conduire'**
  String get protocoleMedicalPermisDeConduire;

  /// No description provided for @realisezLesEpreuvesReglementairesAcuiteBasseVisionCouleurs.
  ///
  /// In fr, this message translates to:
  /// **'Réalisez les épreuves réglementaires : Acuité, Basse vision, Couleurs, Champ visuel et Éblouissement conforme aux exigences nationales.'**
  String get realisezLesEpreuvesReglementairesAcuiteBasseVisionCouleurs;

  /// No description provided for @accompagnementVocal.
  ///
  /// In fr, this message translates to:
  /// **'ACCOMPAGNEMENT VOCAL'**
  String get accompagnementVocal;

  /// No description provided for @guidageVocalAnalyseTempsReel.
  ///
  /// In fr, this message translates to:
  /// **'Guidage Vocal &\nAnalyse Temps Réel'**
  String get guidageVocalAnalyseTempsReel;

  /// No description provided for @lIaAnalyseLaPositionDeVotreVisage.
  ///
  /// In fr, this message translates to:
  /// **'L\'IA analyse la position de votre visage, la distance et la stabilité de votre regard avec des consignes vocales claires.'**
  String get lIaAnalyseLaPositionDeVotreVisage;

  /// No description provided for @attestationQrCode.
  ///
  /// In fr, this message translates to:
  /// **'ATTESTATION QR CODE'**
  String get attestationQrCode;

  /// No description provided for @rapportMedicalCertificatOfficiel.
  ///
  /// In fr, this message translates to:
  /// **'Rapport Médical &\nCertificat Officiel'**
  String get rapportMedicalCertificatOfficiel;

  /// No description provided for @obtenezInstantanementVotreCertificatDAptitudeVisuelleSecurise.
  ///
  /// In fr, this message translates to:
  /// **'Obtenez instantanément votre certificat d\'aptitude visuelle sécurisé avec QR Code, prêt pour vos démarches de permis.'**
  String get obtenezInstantanementVotreCertificatDAptitudeVisuelleSecurise;

  /// No description provided for @seConnecterDemarrer.
  ///
  /// In fr, this message translates to:
  /// **'Se Connecter / Démarrer'**
  String get seConnecterDemarrer;

  /// No description provided for @relancerLeGuideInteractif.
  ///
  /// In fr, this message translates to:
  /// **'Relancer le Guide Interactif'**
  String get relancerLeGuideInteractif;

  /// No description provided for @monProfil.
  ///
  /// In fr, this message translates to:
  /// **'Mon Profil'**
  String get monProfil;

  /// No description provided for @reglages.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get reglages;

  /// No description provided for @conducteur.
  ///
  /// In fr, this message translates to:
  /// **'Conducteur'**
  String get conducteur;

  /// No description provided for @assistantMedicalIa.
  ///
  /// In fr, this message translates to:
  /// **'Assistant Médical IA'**
  String get assistantMedicalIa;

  /// No description provided for @aiCompanionMessage.
  ///
  /// In fr, this message translates to:
  /// **'Je vais vous accompagner durant toute votre évaluation visuelle assistée par Intelligence Artificielle.'**
  String get aiCompanionMessage;

  /// No description provided for @repasserLExamen.
  ///
  /// In fr, this message translates to:
  /// **'Repasser l\'Examen'**
  String get repasserLExamen;

  /// No description provided for @commencerUnExamenVisuel.
  ///
  /// In fr, this message translates to:
  /// **'Commencer un Examen Visuel'**
  String get commencerUnExamenVisuel;

  /// No description provided for @statutDAptitudeActuel.
  ///
  /// In fr, this message translates to:
  /// **'Statut d\'Aptitude Actuel'**
  String get statutDAptitudeActuel;

  /// No description provided for @dernierExamenValide.
  ///
  /// In fr, this message translates to:
  /// **'Dernier examen validé le {date}. Certificat conforme pour permis de conduire.'**
  String dernierExamenValide(String date);

  /// No description provided for @aucunExamenCompletRecemment.
  ///
  /// In fr, this message translates to:
  /// **'Aucun examen complété récemment. Effectuez votre dépistage réglementaire pour générer votre certificat d\'aptitude visuelle.'**
  String get aucunExamenCompletRecemment;

  /// No description provided for @monHistoriqueSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Consulter mes tests passés'**
  String get monHistoriqueSubtitle;

  /// No description provided for @certificatIa.
  ///
  /// In fr, this message translates to:
  /// **'Certificat IA'**
  String get certificatIa;

  /// No description provided for @attestationQrCodeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Attestation & QR Code'**
  String get attestationQrCodeSubtitle;

  /// No description provided for @prochainControle.
  ///
  /// In fr, this message translates to:
  /// **'Prochain contrôle recommandé dans {hours}h {minutes}min'**
  String prochainControle(int hours, int minutes);

  /// No description provided for @allerALaPageSuivante.
  ///
  /// In fr, this message translates to:
  /// **'→ Aller à la page suivante'**
  String get allerALaPageSuivante;

  /// No description provided for @adresseEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse E-mail'**
  String get adresseEmail;

  /// No description provided for @motDePasse.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get motDePasse;

  /// No description provided for @seConnecter.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get seConnecter;

  /// No description provided for @emailInvalide.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir une adresse e-mail valide.'**
  String get emailInvalide;

  /// No description provided for @motDePasseRequisLogin.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir votre mot de passe.'**
  String get motDePasseRequisLogin;

  /// No description provided for @emailOuMotDePasseIncorrect.
  ///
  /// In fr, this message translates to:
  /// **'Adresse e-mail ou mot de passe incorrect. Veuillez réessayer.'**
  String get emailOuMotDePasseIncorrect;

  /// No description provided for @connexionGoogleAnnulee.
  ///
  /// In fr, this message translates to:
  /// **'Connexion Google annulée ou indisponible.'**
  String get connexionGoogleAnnulee;

  /// No description provided for @echecConnexionGoogle.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la connexion Google : {error}'**
  String echecConnexionGoogle(String error);

  /// No description provided for @sectionCompte.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get sectionCompte;

  /// No description provided for @informationsConducteurEtPermis.
  ///
  /// In fr, this message translates to:
  /// **'Informations Conducteur & Permis'**
  String get informationsConducteurEtPermis;

  /// No description provided for @modifierDonneesPreRemplies.
  ///
  /// In fr, this message translates to:
  /// **'Modifier les données pré-remplies pour les dépistages'**
  String get modifierDonneesPreRemplies;

  /// No description provided for @seDeconnecterTile.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get seDeconnecterTile;

  /// No description provided for @supprimerProfilAppareil.
  ///
  /// In fr, this message translates to:
  /// **'Supprime le profil de cet appareil'**
  String get supprimerProfilAppareil;

  /// No description provided for @sectionDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Dépistage'**
  String get sectionDepistage;

  /// No description provided for @sonsDuDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Sons du dépistage'**
  String get sonsDuDepistage;

  /// No description provided for @bipsValidationOptotypes.
  ///
  /// In fr, this message translates to:
  /// **'Bips de validation des optotypes'**
  String get bipsValidationOptotypes;

  /// No description provided for @validationVocaleLettres.
  ///
  /// In fr, this message translates to:
  /// **'Validation vocale des lettres'**
  String get validationVocaleLettres;

  /// No description provided for @reconnaissanceVocalePendantTest.
  ///
  /// In fr, this message translates to:
  /// **'Reconnaissance vocale pendant le test d\'acuité'**
  String get reconnaissanceVocalePendantTest;

  /// No description provided for @verifierDistanceAuDemarrage.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier la distance au démarrage'**
  String get verifierDistanceAuDemarrage;

  /// No description provided for @rappelReculOptotype.
  ///
  /// In fr, this message translates to:
  /// **'Rappel de recul si l\'optotype n\'est pas lisible'**
  String get rappelReculOptotype;

  /// No description provided for @sectionEvaluationFatigue.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation de la Fatigue Visuelle (5H)'**
  String get sectionEvaluationFatigue;

  /// No description provided for @simuler5hEcoulees.
  ///
  /// In fr, this message translates to:
  /// **'Simuler 5h écoulées depuis le test initial'**
  String get simuler5hEcoulees;

  /// No description provided for @declencherRappelFatigue.
  ///
  /// In fr, this message translates to:
  /// **'Déclenche immédiatement le rappel de test de fatigue'**
  String get declencherRappelFatigue;

  /// No description provided for @lancerTestFatigueVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Lancer le test de fatigue visuelle'**
  String get lancerTestFatigueVisuelle;

  /// No description provided for @testCffContrasteVitesse.
  ///
  /// In fr, this message translates to:
  /// **'Test CFF, Sensibilité au contraste & Vitesse de lecture'**
  String get testCffContrasteVitesse;

  /// No description provided for @sectionCompteEtDonnees.
  ///
  /// In fr, this message translates to:
  /// **'Compte et données'**
  String get sectionCompteEtDonnees;

  /// No description provided for @langue.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get langue;

  /// No description provided for @consentementEtConfidentialite.
  ///
  /// In fr, this message translates to:
  /// **'Consentement et confidentialité'**
  String get consentementEtConfidentialite;

  /// No description provided for @loiConsentement.
  ///
  /// In fr, this message translates to:
  /// **'Loi n° 2024/017, art. 41 — consulter ou retirer'**
  String get loiConsentement;

  /// No description provided for @revoirTutorielAccueil.
  ///
  /// In fr, this message translates to:
  /// **'Revoir le tutoriel d\'accueil'**
  String get revoirTutorielAccueil;

  /// No description provided for @rejouerOnboarding.
  ///
  /// In fr, this message translates to:
  /// **'Rejouer l\'expérience d\'onboarding en 9 étapes'**
  String get rejouerOnboarding;

  /// No description provided for @securiteDesDonneesTile.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité des données'**
  String get securiteDesDonneesTile;

  /// No description provided for @chiffrementAes256.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrement AES-256'**
  String get chiffrementAes256;

  /// No description provided for @effacerDonneesLocalesTile.
  ///
  /// In fr, this message translates to:
  /// **'Effacer les données locales'**
  String get effacerDonneesLocalesTile;

  /// No description provided for @profilReglagesEtSessions.
  ///
  /// In fr, this message translates to:
  /// **'Profil, réglages et sessions de dépistage'**
  String get profilReglagesEtSessions;

  /// No description provided for @sectionAPropos.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get sectionAPropos;

  /// No description provided for @versionApp.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get versionApp;

  /// No description provided for @aideTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aide'**
  String get aideTitle;

  /// No description provided for @commentUtiliserLeDepistageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment utiliser le dépistage'**
  String get commentUtiliserLeDepistageSubtitle;

  /// No description provided for @aboutContent.
  ///
  /// In fr, this message translates to:
  /// **'Version 1.0.0\\n\\nDépistage visuel réglementaire de l\'aptitude à la conduite.\\n\\nConforme à l\'Arrêté N° 001/MINT/MINSANTE du 15/01/2024 et à la Loi n° 2024/017 sur la protection des données personnelles.'**
  String get aboutContent;

  /// No description provided for @helpContent.
  ///
  /// In fr, this message translates to:
  /// **'1. Tenez le téléphone à environ 40 cm du visage.\\n2. Lisez chaque lettre affichée à haute voix (validation vocale).\\n3. Un clavier de secours est disponible si la voix n\'est pas reconnue.\\n4. Couvrez un œil pendant le test d\'acuité, puis l\'autre.\\n5. À la fin, le rapport d\'aptitude est consultable et exportable en PDF.'**
  String get helpContent;

  /// No description provided for @chauffeurTaxi.
  ///
  /// In fr, this message translates to:
  /// **'Chauffeur de taxi'**
  String get chauffeurTaxi;

  /// No description provided for @chauffeurBus.
  ///
  /// In fr, this message translates to:
  /// **'Chauffeur de bus'**
  String get chauffeurBus;

  /// No description provided for @chauffeurCamion.
  ///
  /// In fr, this message translates to:
  /// **'Chauffeur de camion'**
  String get chauffeurCamion;

  /// No description provided for @motoTaxi.
  ///
  /// In fr, this message translates to:
  /// **'Moto-taxi'**
  String get motoTaxi;

  /// No description provided for @permisCategorie.
  ///
  /// In fr, this message translates to:
  /// **'Permis Catégorie B'**
  String get permisCategorie;

  /// No description provided for @age.
  ///
  /// In fr, this message translates to:
  /// **'Âge'**
  String get age;

  /// No description provided for @ageAns.
  ///
  /// In fr, this message translates to:
  /// **'{age} ans'**
  String ageAns(int age);

  /// No description provided for @genre.
  ///
  /// In fr, this message translates to:
  /// **'Genre'**
  String get genre;

  /// No description provided for @homme.
  ///
  /// In fr, this message translates to:
  /// **'Homme'**
  String get homme;

  /// No description provided for @femme.
  ///
  /// In fr, this message translates to:
  /// **'Femme'**
  String get femme;

  /// No description provided for @depistage.
  ///
  /// In fr, this message translates to:
  /// **'Dépistage'**
  String get depistage;

  /// No description provided for @complete.
  ///
  /// In fr, this message translates to:
  /// **'Complété'**
  String get complete;

  /// No description provided for @enAttente.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get enAttente;

  /// No description provided for @nomComplet.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get nomComplet;

  /// No description provided for @nCniIdentifiant.
  ///
  /// In fr, this message translates to:
  /// **'N° CNI / Identifiant'**
  String get nCniIdentifiant;

  /// No description provided for @email.
  ///
  /// In fr, this message translates to:
  /// **'E-mail'**
  String get email;

  /// No description provided for @telephone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get telephone;

  /// No description provided for @regionDeResidence.
  ///
  /// In fr, this message translates to:
  /// **'Région de résidence'**
  String get regionDeResidence;

  /// No description provided for @verresCorrecteurs.
  ///
  /// In fr, this message translates to:
  /// **'Verres correcteurs'**
  String get verresCorrecteurs;

  /// No description provided for @ouiLunettesLentilles.
  ///
  /// In fr, this message translates to:
  /// **'OUI (Lunettes/Lentilles)'**
  String get ouiLunettesLentilles;

  /// No description provided for @non.
  ///
  /// In fr, this message translates to:
  /// **'NON'**
  String get non;

  /// No description provided for @nonRenseigne.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get nonRenseigne;

  /// No description provided for @nonRenseignee.
  ///
  /// In fr, this message translates to:
  /// **'Non renseignée'**
  String get nonRenseignee;

  /// No description provided for @acuiteVisuelleDroit.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle OD (Droit)'**
  String get acuiteVisuelleDroit;

  /// No description provided for @acuiteVisuelleGauche.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle OG (Gauche)'**
  String get acuiteVisuelleGauche;

  /// No description provided for @sensibiliteEblouissement.
  ///
  /// In fr, this message translates to:
  /// **'Sensibilité Éblouissement'**
  String get sensibiliteEblouissement;

  /// No description provided for @visionCouleurs.
  ///
  /// In fr, this message translates to:
  /// **'Vision des Couleurs (Ishihara)'**
  String get visionCouleurs;

  /// No description provided for @conforme.
  ///
  /// In fr, this message translates to:
  /// **'Conforme'**
  String get conforme;

  /// No description provided for @nonEvalue.
  ///
  /// In fr, this message translates to:
  /// **'Non évalué'**
  String get nonEvalue;

  /// No description provided for @modifierLeProfil.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le Profil'**
  String get modifierLeProfil;

  /// No description provided for @attestationIa.
  ///
  /// In fr, this message translates to:
  /// **'Attestation IA'**
  String get attestationIa;

  /// No description provided for @enregistrerMesDonneesPersonnelles.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrez vos informations personnelles pour débuter les évaluations médicales et générer votre certificat d\'aptitude visuelle.'**
  String get enregistrerMesDonneesPersonnelles;

  /// No description provided for @creerMonProfilConducteur.
  ///
  /// In fr, this message translates to:
  /// **'Créer mon Profil Conducteur'**
  String get creerMonProfilConducteur;

  /// No description provided for @terminerLeGuide.
  ///
  /// In fr, this message translates to:
  /// **'✓ Terminer le Guide & Démarrer'**
  String get terminerLeGuide;

  /// No description provided for @testVisuelReglementaire.
  ///
  /// In fr, this message translates to:
  /// **'Test Visuel Réglementaire'**
  String get testVisuelReglementaire;

  /// No description provided for @testVisuelReglementaireSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépistage médical officiel (Acuité ETDRS, Vision de près, Champ visuel, Feux tricolores & Éblouissement).'**
  String get testVisuelReglementaireSubtitle;

  /// No description provided for @standardOrdreNational.
  ///
  /// In fr, this message translates to:
  /// **'Standard Ordre National (5 Épreuves)'**
  String get standardOrdreNational;

  /// No description provided for @testDeFatigueVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Test de Fatigue Visuelle'**
  String get testDeFatigueVisuelle;

  /// No description provided for @testDeFatigueVisuelleSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation de la dégradation visuelle post-effort (CFF Fusion Lumineuse, Contraste Landolt, Vitesse de lecture).'**
  String get testDeFatigueVisuelleSubtitle;

  /// No description provided for @indiceVfi.
  ///
  /// In fr, this message translates to:
  /// **'Indice VFI (0 - 100%)'**
  String get indiceVfi;

  /// No description provided for @nomCompletLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet *'**
  String get nomCompletLabel;

  /// No description provided for @nomCompletHint.
  ///
  /// In fr, this message translates to:
  /// **'Noms et prénoms du conducteur'**
  String get nomCompletHint;

  /// No description provided for @nomCompletRequis.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet requis'**
  String get nomCompletRequis;

  /// No description provided for @dateDeNaissanceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance *'**
  String get dateDeNaissanceLabel;

  /// No description provided for @dateDeNaissanceHint.
  ///
  /// In fr, this message translates to:
  /// **'JJ/MM/AAAA'**
  String get dateDeNaissanceHint;

  /// No description provided for @dateDeNaissanceRequise.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance requise'**
  String get dateDeNaissanceRequise;

  /// No description provided for @numeroDeTelephoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone *'**
  String get numeroDeTelephoneLabel;

  /// No description provided for @numeroDeTelephoneRequis.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone requis'**
  String get numeroDeTelephoneRequis;

  /// No description provided for @typePieceIdentite.
  ///
  /// In fr, this message translates to:
  /// **'Type de pièce d\'identité *'**
  String get typePieceIdentite;

  /// No description provided for @nDePermisLabel.
  ///
  /// In fr, this message translates to:
  /// **'N° de permis de conduire *'**
  String get nDePermisLabel;

  /// No description provided for @nDeCniLabel.
  ///
  /// In fr, this message translates to:
  /// **'N° de CNI *'**
  String get nDeCniLabel;

  /// No description provided for @nDePermisHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex : CB-2024-XXXX'**
  String get nDePermisHint;

  /// No description provided for @nDeCniHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex : 104567890'**
  String get nDeCniHint;

  /// No description provided for @nDePermisRequis.
  ///
  /// In fr, this message translates to:
  /// **'N° de permis requis'**
  String get nDePermisRequis;

  /// No description provided for @nDeCniRequis.
  ///
  /// In fr, this message translates to:
  /// **'N° de CNI requis'**
  String get nDeCniRequis;

  /// No description provided for @localisationActuelleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Localisation actuelle *'**
  String get localisationActuelleLabel;

  /// No description provided for @localisationActuelleHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex : Yaoundé, Centre (ou Douala, Akwa)'**
  String get localisationActuelleHint;

  /// No description provided for @localisationActuelleRequise.
  ///
  /// In fr, this message translates to:
  /// **'Localisation actuelle requise'**
  String get localisationActuelleRequise;

  /// No description provided for @classeDePermisLabel.
  ///
  /// In fr, this message translates to:
  /// **'Classe de permis visée *'**
  String get classeDePermisLabel;

  /// No description provided for @demarrerLeDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer le dépistage'**
  String get demarrerLeDepistage;

  /// No description provided for @lourd.
  ///
  /// In fr, this message translates to:
  /// **'Lourd'**
  String get lourd;

  /// No description provided for @leger.
  ///
  /// In fr, this message translates to:
  /// **'Léger'**
  String get leger;

  /// No description provided for @aCouperParLAgent.
  ///
  /// In fr, this message translates to:
  /// **'À cocher par l\'agent. Le barème impose alors > 6/10 (léger) ou ≥ 8/10 (lourd) sur l\'œil unique.'**
  String get aCouperParLAgent;

  /// No description provided for @chiffrementDeBoutEnBout.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrement de bout en bout'**
  String get chiffrementDeBoutEnBout;

  /// No description provided for @chiffrementDeBoutEnBoutBody.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les données nominatives, les enregistrements vocaux transitoires et les scores d\'aptitude sont chiffrés (AES-256). L\'accès est réservé aux médecins agréés et aux autorités ministérielles compétentes.'**
  String get chiffrementDeBoutEnBoutBody;

  /// No description provided for @minimisationDesDonnees.
  ///
  /// In fr, this message translates to:
  /// **'Minimisation des données (art. 13-14)'**
  String get minimisationDesDonnees;

  /// No description provided for @minimisationDesDonneesBody.
  ///
  /// In fr, this message translates to:
  /// **'Seuls les résultats finaux d\'aptitude visuelle sont archivés. Les flux vidéo bruts du visage ne quittent jamais la mémoire vive de l\'appareil et sont détruits à la fin de la capture.'**
  String get minimisationDesDonneesBody;

  /// No description provided for @droitDopposition.
  ///
  /// In fr, this message translates to:
  /// **'Droit d\'opposition au profilage (art. 44)'**
  String get droitDopposition;

  /// No description provided for @droitDoppositionBody.
  ///
  /// In fr, this message translates to:
  /// **'Vous pouvez vous opposer à tout profilage algorithmique. Vos réponses font l\'objet d\'une notation transparente, contestable auprès de l\'agent dépisteur.'**
  String get droitDoppositionBody;

  /// No description provided for @finaliteExclusive.
  ///
  /// In fr, this message translates to:
  /// **'Finalité exclusive'**
  String get finaliteExclusive;

  /// No description provided for @finaliteExclusiveBody.
  ///
  /// In fr, this message translates to:
  /// **'Ces données servent exclusivement à l\'établissement du certificat d\'aptitude visuelle à la conduite (Arrêté N° 001/MINT/MINSANTE du 15/01/2024).'**
  String get finaliteExclusiveBody;

  /// No description provided for @continuerVersEnregistrement.
  ///
  /// In fr, this message translates to:
  /// **'Continuer vers l\'Enregistrement du Conducteur'**
  String get continuerVersEnregistrement;

  /// No description provided for @jeConsensAuTraitement.
  ///
  /// In fr, this message translates to:
  /// **'Je consens au traitement de mes données'**
  String get jeConsensAuTraitement;

  /// No description provided for @consentementEtProtectionLegale.
  ///
  /// In fr, this message translates to:
  /// **'Consentement & Protection Légale'**
  String get consentementEtProtectionLegale;

  /// No description provided for @consentementEtProtectionLegaleDesc.
  ///
  /// In fr, this message translates to:
  /// **'Cette étape enregistre votre accord explicite pour l\'évaluation visuelle conforme à la Loi n° 2024/017 relative aux données à caractère personnel.'**
  String get consentementEtProtectionLegaleDesc;

  /// No description provided for @chiffrementEtConfidentialite.
  ///
  /// In fr, this message translates to:
  /// **'Chiffrement AES-256 & Confidentialité'**
  String get chiffrementEtConfidentialite;

  /// No description provided for @chiffrementEtConfidentialiteDesc.
  ///
  /// In fr, this message translates to:
  /// **'Vos flux vidéo bruts sont traités localement sur l\'appareil et détruits à la fin de la capture. Seuls vos scores réglementaires sont chiffrés.'**
  String get chiffrementEtConfidentialiteDesc;

  /// No description provided for @validationEtEtapeSuivante.
  ///
  /// In fr, this message translates to:
  /// **'Validation & Étape Suivante'**
  String get validationEtEtapeSuivante;

  /// No description provided for @validationEtEtapeSuivanteDesc.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur le bouton ci-dessous pour valider votre consentement et passer à l\'enregistrement du conducteur.'**
  String get validationEtEtapeSuivanteDesc;

  /// No description provided for @allerAInscriptionConducteur.
  ///
  /// In fr, this message translates to:
  /// **'→ Aller à l\'Inscription Conducteur'**
  String get allerAInscriptionConducteur;

  /// No description provided for @identiteEtPermis.
  ///
  /// In fr, this message translates to:
  /// **'Identité & Permis du Conducteur'**
  String get identiteEtPermis;

  /// No description provided for @identiteEtPermisDesc.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez ici le Nom complet, la pièce d\'identité (Permis ou CNI) et la localisation actuelle du conducteur.'**
  String get identiteEtPermisDesc;

  /// No description provided for @categorieDePermis.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de Permis Visée'**
  String get categorieDePermis;

  /// No description provided for @categorieDePermisDesc.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez la catégorie de permis (B Léger ou Lourd A/C/D) pour adapter les exigences médicales visuelles.'**
  String get categorieDePermisDesc;

  /// No description provided for @passageALHistorique.
  ///
  /// In fr, this message translates to:
  /// **'Passage à l\'Historique'**
  String get passageALHistorique;

  /// No description provided for @passageALHistoriqueDesc.
  ///
  /// In fr, this message translates to:
  /// **'Passez à la page suivante pour découvrir l\'historique des dépistages et le suivi des dossiers conducteurs.'**
  String get passageALHistoriqueDesc;

  /// No description provided for @allerALHistorique.
  ///
  /// In fr, this message translates to:
  /// **'→ Aller à l\'Historique'**
  String get allerALHistorique;

  /// No description provided for @identiteEtStatutIam.
  ///
  /// In fr, this message translates to:
  /// **'Identité Conducteur & Statut IAM'**
  String get identiteEtStatutIam;

  /// No description provided for @identiteEtStatutIamDesc.
  ///
  /// In fr, this message translates to:
  /// **'Consultez vos informations nominatives, la catégorie de permis et votre statut d\'aptitude visuelle certifié.'**
  String get identiteEtStatutIamDesc;

  /// No description provided for @dossierMedicalEtBilanClinique.
  ///
  /// In fr, this message translates to:
  /// **'Dossier Médical & Bilan Clinique'**
  String get dossierMedicalEtBilanClinique;

  /// No description provided for @dossierMedicalEtBilanCliniqueDesc.
  ///
  /// In fr, this message translates to:
  /// **'Accédez à la synthèse complète de vos tests et modifiez vos informations candidat à tout moment.'**
  String get dossierMedicalEtBilanCliniqueDesc;

  /// No description provided for @terminerLeGuideEtDemarrer.
  ///
  /// In fr, this message translates to:
  /// **'✓ Terminer le Guide & Démarrer'**
  String get terminerLeGuideEtDemarrer;

  /// No description provided for @dashboardTutorialTitleAi.
  ///
  /// In fr, this message translates to:
  /// **'Assistant Médical IA'**
  String get dashboardTutorialTitleAi;

  /// No description provided for @dashboardTutorialDescAi.
  ///
  /// In fr, this message translates to:
  /// **'C\'est votre centre de commande. Appuyez sur \"Commencer un Examen Visuel\" pour lancer l\'évaluation guidée par l\'intelligence artificielle.'**
  String get dashboardTutorialDescAi;

  /// No description provided for @dashboardTutorialTitleStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut d\'Aptitude Actuel'**
  String get dashboardTutorialTitleStatus;

  /// No description provided for @dashboardTutorialDescStatus.
  ///
  /// In fr, this message translates to:
  /// **'Consultez instantanément votre résultat réglementaire : APTE, À ÉVALUER, ou INAPTE. Votre dernier examen validé s\'affiche ici.'**
  String get dashboardTutorialDescStatus;

  /// No description provided for @dashboardTutorialTitleStart.
  ///
  /// In fr, this message translates to:
  /// **'Lancement du Dépistage'**
  String get dashboardTutorialTitleStart;

  /// No description provided for @dashboardTutorialDescStart.
  ///
  /// In fr, this message translates to:
  /// **'Passez à la page suivante pour découvrir la Déclaration de Consentement Éclairé requise avant tout examen visuel.'**
  String get dashboardTutorialDescStart;

  /// No description provided for @etapeXSurY.
  ///
  /// In fr, this message translates to:
  /// **'Étape {current} sur {total}'**
  String etapeXSurY(Object current, Object total);

  /// No description provided for @onboardingTitle1.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation Visuelle Assistée par IA'**
  String get onboardingTitle1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In fr, this message translates to:
  /// **'Protocole Médical Permis de Conduire'**
  String get onboardingTitle2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In fr, this message translates to:
  /// **'Guidage Vocal & Analyse Temps Réel'**
  String get onboardingTitle3;

  /// No description provided for @onboardingTitle4.
  ///
  /// In fr, this message translates to:
  /// **'Rapport Médical & Certificat Officiel'**
  String get onboardingTitle4;

  /// No description provided for @onboardingDesc1.
  ///
  /// In fr, this message translates to:
  /// **'Évaluez avec précision votre acuité visuelle de près et de loin grâce à nos algorithmes d\'IA médicale spécialisés pour les conducteurs.'**
  String get onboardingDesc1;

  /// No description provided for @onboardingDesc2.
  ///
  /// In fr, this message translates to:
  /// **'Effectuez les tests réglementaires : Acuité, Basse vision, Couleurs, Champ visuel et Éblouissement selon les exigences nationales.'**
  String get onboardingDesc2;

  /// No description provided for @onboardingDesc3.
  ///
  /// In fr, this message translates to:
  /// **'L\'IA analyse la position de votre visage, la distance et la stabilité du regard avec des instructions vocales claires.'**
  String get onboardingDesc3;

  /// No description provided for @onboardingDesc4.
  ///
  /// In fr, this message translates to:
  /// **'Obtenez instantanément votre attestation d\'aptitude visuelle sécurisée avec QR Code, prête pour vos démarches de permis.'**
  String get onboardingDesc4;

  /// No description provided for @onboardingLoginStart.
  ///
  /// In fr, this message translates to:
  /// **'Connexion / Démarrer'**
  String get onboardingLoginStart;

  /// No description provided for @continuerLexploration.
  ///
  /// In fr, this message translates to:
  /// **'Continuer l\'exploration'**
  String get continuerLexploration;

  /// No description provided for @commencerMonPremierDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Commencer mon premier Dépistage'**
  String get commencerMonPremierDepistage;

  /// No description provided for @conditionsValidees.
  ///
  /// In fr, this message translates to:
  /// **'Conditions validées : {count} / {total}'**
  String conditionsValidees(Object count, Object total);

  /// No description provided for @guideInteractifEtape.
  ///
  /// In fr, this message translates to:
  /// **'GUIDE INTERACTIF — ÉTAPE {current}/{total}'**
  String guideInteractifEtape(Object current, Object total);

  /// No description provided for @etapeSuivante.
  ///
  /// In fr, this message translates to:
  /// **'→ Étape Suivante'**
  String get etapeSuivante;

  /// No description provided for @pageSuivante.
  ///
  /// In fr, this message translates to:
  /// **'→ Page Suivante'**
  String get pageSuivante;

  /// No description provided for @creationDuProfilTitle.
  ///
  /// In fr, this message translates to:
  /// **'Création du Profil'**
  String get creationDuProfilTitle;

  /// No description provided for @infosEtSecurite.
  ///
  /// In fr, this message translates to:
  /// **'Infos & Sécurité'**
  String get infosEtSecurite;

  /// No description provided for @validationOtp.
  ///
  /// In fr, this message translates to:
  /// **'Validation OTP'**
  String get validationOtp;

  /// No description provided for @ajouterUnePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo'**
  String get ajouterUnePhoto;

  /// No description provided for @motDePasseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe *'**
  String get motDePasseLabel;

  /// No description provided for @dateDeNaissanceLabelField.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance *'**
  String get dateDeNaissanceLabelField;

  /// No description provided for @dateDeNaissanceHintSelect.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez votre date de naissance'**
  String get dateDeNaissanceHintSelect;

  /// No description provided for @pwdReq8Chars.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 8 caractères'**
  String get pwdReq8Chars;

  /// No description provided for @pwdReq1Upper.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 1 majuscule (A-Z)'**
  String get pwdReq1Upper;

  /// No description provided for @pwdReq1Lower.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 1 minuscule (a-z)'**
  String get pwdReq1Lower;

  /// No description provided for @pwdReq1Digit.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 1 chiffre (0-9)'**
  String get pwdReq1Digit;

  /// No description provided for @pwdReq1Special.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 1 caractère spécial (ex: @, #, \$, !)'**
  String get pwdReq1Special;

  /// No description provided for @envoyerLeCodeDeVerification.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le Code de Vérification'**
  String get envoyerLeCodeDeVerification;

  /// No description provided for @codeOtp6Chiffres.
  ///
  /// In fr, this message translates to:
  /// **'Code OTP à 6 chiffres *'**
  String get codeOtp6Chiffres;

  /// No description provided for @validerEtCreerMonProfil.
  ///
  /// In fr, this message translates to:
  /// **'Valider et créer mon profil'**
  String get validerEtCreerMonProfil;

  /// No description provided for @jobTaxi.
  ///
  /// In fr, this message translates to:
  /// **'Taxi'**
  String get jobTaxi;

  /// No description provided for @jobChauffeurBus.
  ///
  /// In fr, this message translates to:
  /// **'Chauffeur bus'**
  String get jobChauffeurBus;

  /// No description provided for @jobCamion.
  ///
  /// In fr, this message translates to:
  /// **'Camion'**
  String get jobCamion;

  /// No description provided for @jobMototaxi.
  ///
  /// In fr, this message translates to:
  /// **'Mototaxi'**
  String get jobMototaxi;

  /// No description provided for @bonjourUser.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour {name}'**
  String bonjourUser(Object name);

  /// No description provided for @aEvaluer.
  ///
  /// In fr, this message translates to:
  /// **'À ÉVALUER'**
  String get aEvaluer;

  /// No description provided for @navAccueil.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navAccueil;

  /// No description provided for @navExamen.
  ///
  /// In fr, this message translates to:
  /// **'Examen'**
  String get navExamen;

  /// No description provided for @navHistorique.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get navHistorique;

  /// No description provided for @navCertificat.
  ///
  /// In fr, this message translates to:
  /// **'Certificat'**
  String get navCertificat;

  /// No description provided for @navProfil.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfil;

  /// No description provided for @ageLabelFormat.
  ///
  /// In fr, this message translates to:
  /// **'Âge: {age} ans • {gender}'**
  String ageLabelFormat(Object age, Object gender);

  /// No description provided for @emptyHistorySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Vos résultats d\'évaluations visuelles apparaîtront ici dès que vous aurez complété un test.'**
  String get emptyHistorySubtitle;

  /// No description provided for @certificatAptitudeVisuelleTitle.
  ///
  /// In fr, this message translates to:
  /// **'CERTIFICAT D\'APTITUDE VISUELLE À LA CONDUITE AUTOMOBILE'**
  String get certificatAptitudeVisuelleTitle;

  /// No description provided for @certificatConformeArrete.
  ///
  /// In fr, this message translates to:
  /// **'Conforme à l\'Arrêté N° 001/MINT/MINSANTE du 15/01/2024'**
  String get certificatConformeArrete;

  /// No description provided for @section1IdentiteConducteur.
  ///
  /// In fr, this message translates to:
  /// **'1. Identité du Conducteur Dépisté'**
  String get section1IdentiteConducteur;

  /// No description provided for @section2SyntheseEvaluations.
  ///
  /// In fr, this message translates to:
  /// **'2. Synthèse des Évaluations Cliniques IA'**
  String get section2SyntheseEvaluations;

  /// No description provided for @section3DecisionAptitude.
  ///
  /// In fr, this message translates to:
  /// **'3. Décision et Aptitude Réglementaire'**
  String get section3DecisionAptitude;

  /// No description provided for @nomEtPrenom.
  ///
  /// In fr, this message translates to:
  /// **'Nom & Prénom'**
  String get nomEtPrenom;

  /// No description provided for @numCniPasseport.
  ///
  /// In fr, this message translates to:
  /// **'N° CNI / Passeport'**
  String get numCniPasseport;

  /// No description provided for @permisConduireVise.
  ///
  /// In fr, this message translates to:
  /// **'Permis de Conduire Visé'**
  String get permisConduireVise;

  /// No description provided for @categorieB.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie B'**
  String get categorieB;

  /// No description provided for @nonLabel.
  ///
  /// In fr, this message translates to:
  /// **'NON'**
  String get nonLabel;

  /// No description provided for @ouiLabel.
  ///
  /// In fr, this message translates to:
  /// **'OUI'**
  String get ouiLabel;

  /// No description provided for @acuiteVisuelleBinoculaire.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle Binoculaire (AV)'**
  String get acuiteVisuelleBinoculaire;

  /// No description provided for @visionBinoculaireDePres.
  ///
  /// In fr, this message translates to:
  /// **'Vision Binoculaire de Près (VP)'**
  String get visionBinoculaireDePres;

  /// No description provided for @champVisuelPeripherique.
  ///
  /// In fr, this message translates to:
  /// **'Champ Visuel Périphérique (CV)'**
  String get champVisuelPeripherique;

  /// No description provided for @tempsRecuperationEblouissement.
  ///
  /// In fr, this message translates to:
  /// **'Temps de Récupération Éblouissement'**
  String get tempsRecuperationEblouissement;

  /// No description provided for @visionChromatiqueIshihara.
  ///
  /// In fr, this message translates to:
  /// **'Vision Chromatique (Ishihara)'**
  String get visionChromatiqueIshihara;

  /// No description provided for @nonEvaluePending.
  ///
  /// In fr, this message translates to:
  /// **'Non évalué (Examen en attente)'**
  String get nonEvaluePending;

  /// No description provided for @enAttenteDunDepistage.
  ///
  /// In fr, this message translates to:
  /// **'EN ATTENTE D\'UN DÉPISTAGE'**
  String get enAttenteDunDepistage;

  /// No description provided for @examenNonRealiseDesc.
  ///
  /// In fr, this message translates to:
  /// **'Examen non réalisé. Veuillez effectuer le dépistage visuel complet pour obtenir votre verdict d\'aptitude.'**
  String get examenNonRealiseDesc;

  /// No description provided for @donneesNominativesChiffrees.
  ///
  /// In fr, this message translates to:
  /// **'Données Nominatives Chiffrées'**
  String get donneesNominativesChiffrees;

  /// No description provided for @lensembleDesInformationsPersonnellesEtResultats.
  ///
  /// In fr, this message translates to:
  /// **'L\'ensemble des informations personnelles et résultats de tests visuels sont chiffrés avec la clé AES-256 de votre appareil.'**
  String get lensembleDesInformationsPersonnellesEtResultats;

  /// No description provided for @traitementVideoLocal.
  ///
  /// In fr, this message translates to:
  /// **'Traitement Vidéo Local'**
  String get traitementVideoLocal;

  /// No description provided for @aucunFluxVideoDansLeCloud.
  ///
  /// In fr, this message translates to:
  /// **'Aucun Flux Vidéo dans le Cloud'**
  String get aucunFluxVideoDansLeCloud;

  /// No description provided for @leTraitementDimageDuVisageEtLe.
  ///
  /// In fr, this message translates to:
  /// **'Le traitement d\'image du visage et le suivi du regard s\'effectuent à 100% dans la mémoire vive de votre smartphone.'**
  String get leTraitementDimageDuVisageEtLe;

  /// No description provided for @conformiteLoi2024017.
  ///
  /// In fr, this message translates to:
  /// **'Conformité Loi 2024/017'**
  String get conformiteLoi2024017;

  /// No description provided for @cadreReglementaireStrict.
  ///
  /// In fr, this message translates to:
  /// **'Cadre Réglementaire Strict'**
  String get cadreReglementaireStrict;

  /// No description provided for @respectIntegralDeLaLegislationNationaleSur.
  ///
  /// In fr, this message translates to:
  /// **'Respect intégral de la législation nationale sur la protection des données personnelles à caractère médical.'**
  String get respectIntegralDeLaLegislationNationaleSur;

  /// No description provided for @accesSecuriseIam.
  ///
  /// In fr, this message translates to:
  /// **'Accès Sécurisé IAM'**
  String get accesSecuriseIam;

  /// No description provided for @accesMedicalRestreint.
  ///
  /// In fr, this message translates to:
  /// **'Accès Médical Restreint'**
  String get accesMedicalRestreint;

  /// No description provided for @seulsLesPraticiensEtAutoritesHabilitees.
  ///
  /// In fr, this message translates to:
  /// **'Seuls les praticiens et autorités habilitées disposent du droit de décodage des attestations QR Code.'**
  String get seulsLesPraticiensEtAutoritesHabilitees;

  /// No description provided for @vousEtesPret.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes prêt !'**
  String get vousEtesPret;

  /// No description provided for @changerLaPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Changer la photo'**
  String get changerLaPhoto;

  /// No description provided for @saisissezVotreNomEtPrenom.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre nom et prénom'**
  String get saisissezVotreNomEtPrenom;

  /// No description provided for @unCodeDeVerificationA6ChiffresAEte.
  ///
  /// In fr, this message translates to:
  /// **'Un code de vérification à 6 chiffres a été envoyé à '**
  String get unCodeDeVerificationA6ChiffresAEte;

  /// No description provided for @saisissezLeCiDessousPourCreerVotre.
  ///
  /// In fr, this message translates to:
  /// **'. Saisissez-le ci-dessous pour créer votre compte.'**
  String get saisissezLeCiDessousPourCreerVotre;

  /// No description provided for @touchezNimporteQuelleEtapeDuParcours.
  ///
  /// In fr, this message translates to:
  /// **'Touchez n\'importe quelle étape du parcours pour la découvrir :'**
  String get touchezNimporteQuelleEtapeDuParcours;

  /// No description provided for @demarrerUnExamen.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer un Examen'**
  String get demarrerUnExamen;

  /// No description provided for @accesDirectAuxTestsVisuelsGuides.
  ///
  /// In fr, this message translates to:
  /// **'Accès direct aux tests visuels guidés par l\'IA avec pré-requis de distance et guidage vocal.'**
  String get accesDirectAuxTestsVisuelsGuides;

  /// No description provided for @historiqueEtSuivi.
  ///
  /// In fr, this message translates to:
  /// **'Historique & Suivi'**
  String get historiqueEtSuivi;

  /// No description provided for @consultezVosEvaluationsPassees.
  ///
  /// In fr, this message translates to:
  /// **'Consultez vos évaluations passées, l\'évolution de votre acuité et les statistiques de dépistage.'**
  String get consultezVosEvaluationsPassees;

  /// No description provided for @certificatsEtQrCode.
  ///
  /// In fr, this message translates to:
  /// **'Certificats & QR Code'**
  String get certificatsEtQrCode;

  /// No description provided for @telechargezEtPartagezVosAttestations.
  ///
  /// In fr, this message translates to:
  /// **'Téléchargez et partagez vos attestations médicales au format PDF certifié avec signature numérique.'**
  String get telechargezEtPartagezVosAttestations;

  /// No description provided for @reglagesEtAssistant.
  ///
  /// In fr, this message translates to:
  /// **'Réglages & Assistant'**
  String get reglagesEtAssistant;

  /// No description provided for @personnalisezLaVoixDeLIa.
  ///
  /// In fr, this message translates to:
  /// **'Personnalisez la voix de l\'IA, activez la reconnaissance vocale et configurez le serveur backend.'**
  String get personnalisezLaVoixDeLIa;

  /// No description provided for @step1InscriptionProfil.
  ///
  /// In fr, this message translates to:
  /// **'1. Inscription & Profil'**
  String get step1InscriptionProfil;

  /// No description provided for @step1InscriptionProfilDesc.
  ///
  /// In fr, this message translates to:
  /// **'Saisie de l\'identité, date de naissance, profession et photo du conducteur.'**
  String get step1InscriptionProfilDesc;

  /// No description provided for @step1Duration.
  ///
  /// In fr, this message translates to:
  /// **'1 min'**
  String get step1Duration;

  /// No description provided for @step2ConsentementEclaire.
  ///
  /// In fr, this message translates to:
  /// **'2. Consentement Éclairé'**
  String get step2ConsentementEclaire;

  /// No description provided for @step2ConsentementEclaireDesc.
  ///
  /// In fr, this message translates to:
  /// **'Acceptation des conditions de test conformes à la loi sur les données médicales.'**
  String get step2ConsentementEclaireDesc;

  /// No description provided for @step2Duration.
  ///
  /// In fr, this message translates to:
  /// **'30 sec'**
  String get step2Duration;

  /// No description provided for @step3CalibrationCameraIa.
  ///
  /// In fr, this message translates to:
  /// **'3. Calibration Caméra IA'**
  String get step3CalibrationCameraIa;

  /// No description provided for @step3CalibrationCameraIaDesc.
  ///
  /// In fr, this message translates to:
  /// **'Alignement du visage et étalonnage du suivi oculaire via la caméra frontale.'**
  String get step3CalibrationCameraIaDesc;

  /// No description provided for @step3Duration.
  ///
  /// In fr, this message translates to:
  /// **'45 sec'**
  String get step3Duration;

  /// No description provided for @step4VisionDeLoinSnellen.
  ///
  /// In fr, this message translates to:
  /// **'4. Vision de Loin (Snellen/E)'**
  String get step4VisionDeLoinSnellen;

  /// No description provided for @step4VisionDeLoinSnellenDesc.
  ///
  /// In fr, this message translates to:
  /// **'Lecture des lettres orientées de loin pour mesurer l\'acuité bilatérale (10/10).'**
  String get step4VisionDeLoinSnellenDesc;

  /// No description provided for @step4Duration.
  ///
  /// In fr, this message translates to:
  /// **'1 min'**
  String get step4Duration;

  /// No description provided for @step5VisionDePresParinaud.
  ///
  /// In fr, this message translates to:
  /// **'5. Vision de Près (Parinaud)'**
  String get step5VisionDePresParinaud;

  /// No description provided for @step5VisionDePresParinaudDesc.
  ///
  /// In fr, this message translates to:
  /// **'Test de lecture rapprochée (Parinaud 2 à 14) pour les permis poids lourds.'**
  String get step5VisionDePresParinaudDesc;

  /// No description provided for @step5Duration.
  ///
  /// In fr, this message translates to:
  /// **'45 sec'**
  String get step5Duration;

  /// No description provided for @step6CouleursIshihara.
  ///
  /// In fr, this message translates to:
  /// **'6. Couleurs (Ishihara)'**
  String get step6CouleursIshihara;

  /// No description provided for @step6CouleursIshiharaDesc.
  ///
  /// In fr, this message translates to:
  /// **'Planches pseudoisochromatiques pour détecter le daltonisme et la confusion rouge/vert.'**
  String get step6CouleursIshiharaDesc;

  /// No description provided for @step6Duration.
  ///
  /// In fr, this message translates to:
  /// **'30 sec'**
  String get step6Duration;

  /// No description provided for @step7ChampVisuel.
  ///
  /// In fr, this message translates to:
  /// **'7. Champ Visuel'**
  String get step7ChampVisuel;

  /// No description provided for @step7ChampVisuelDesc.
  ///
  /// In fr, this message translates to:
  /// **'Détection des stimuli lumineux en vision périphérique selon le protocole MRF.'**
  String get step7ChampVisuelDesc;

  /// No description provided for @step7Duration.
  ///
  /// In fr, this message translates to:
  /// **'1.5 min'**
  String get step7Duration;

  /// No description provided for @step8Eblouissement.
  ///
  /// In fr, this message translates to:
  /// **'8. Éblouissement'**
  String get step8Eblouissement;

  /// No description provided for @step8EblouissementDesc.
  ///
  /// In fr, this message translates to:
  /// **'Test de sensibilité au flash lumineux et temps de récupération visuelle nocturne.'**
  String get step8EblouissementDesc;

  /// No description provided for @step8Duration.
  ///
  /// In fr, this message translates to:
  /// **'30 sec'**
  String get step8Duration;

  /// No description provided for @step9DiagnosticIa.
  ///
  /// In fr, this message translates to:
  /// **'9. Diagnostic & IA'**
  String get step9DiagnosticIa;

  /// No description provided for @step9DiagnosticIaDesc.
  ///
  /// In fr, this message translates to:
  /// **'Calcul algorithmique du score global d\'aptitude à la conduite.'**
  String get step9DiagnosticIaDesc;

  /// No description provided for @step9Duration.
  ///
  /// In fr, this message translates to:
  /// **'10 sec'**
  String get step9Duration;

  /// No description provided for @step10CertificatQrCode.
  ///
  /// In fr, this message translates to:
  /// **'10. Certificat QR Code'**
  String get step10CertificatQrCode;

  /// No description provided for @step10CertificatQrCodeDesc.
  ///
  /// In fr, this message translates to:
  /// **'Délivrance de l\'attestation médicale officielle téléchargeable en PDF.'**
  String get step10CertificatQrCodeDesc;

  /// No description provided for @step10Duration.
  ///
  /// In fr, this message translates to:
  /// **'Instantané'**
  String get step10Duration;

  /// No description provided for @accesCameraFrontale.
  ///
  /// In fr, this message translates to:
  /// **'Accès Caméra Frontale'**
  String get accesCameraFrontale;

  /// No description provided for @requisPourLeSuiviDuRegard.
  ///
  /// In fr, this message translates to:
  /// **'Requis pour le suivi du regard, la mesure de la distance et le dépistage de l\'acuité.'**
  String get requisPourLeSuiviDuRegard;

  /// No description provided for @accesStockageLocal.
  ///
  /// In fr, this message translates to:
  /// **'Accès Stockage Local'**
  String get accesStockageLocal;

  /// No description provided for @necessairePourTelechargerVosAttestationsMedicales.
  ///
  /// In fr, this message translates to:
  /// **'Nécessaire pour télécharger vos attestations médicales et rapports au format PDF.'**
  String get necessairePourTelechargerVosAttestationsMedicales;

  /// No description provided for @notificationsDeRappel.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de Rappel'**
  String get notificationsDeRappel;

  /// No description provided for @alertesPourLeRenouvellementPeriodique.
  ///
  /// In fr, this message translates to:
  /// **'Alertes pour le renouvellement périodique obligatoire de votre certificat de permis.'**
  String get alertesPourLeRenouvellementPeriodique;

  /// No description provided for @toutesLesAutorisationsValides.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les Autorisations Valides'**
  String get toutesLesAutorisationsValides;

  /// No description provided for @accorderTousLesAcces.
  ///
  /// In fr, this message translates to:
  /// **'Accorder Tous les Accès'**
  String get accorderTousLesAcces;

  /// No description provided for @lumiereAdequate.
  ///
  /// In fr, this message translates to:
  /// **'Lumière adéquate'**
  String get lumiereAdequate;

  /// No description provided for @endroitBienEclaireSansRefletDirect.
  ///
  /// In fr, this message translates to:
  /// **'Endroit bien éclairé sans reflet direct'**
  String get endroitBienEclaireSansRefletDirect;

  /// No description provided for @cameraPropre.
  ///
  /// In fr, this message translates to:
  /// **'Caméra propre'**
  String get cameraPropre;

  /// No description provided for @essuyerLaLentilleFrontale.
  ///
  /// In fr, this message translates to:
  /// **'Essuyer la lentille frontale'**
  String get essuyerLaLentilleFrontale;

  /// No description provided for @visageDegage.
  ///
  /// In fr, this message translates to:
  /// **'Visage dégagé'**
  String get visageDegage;

  /// No description provided for @retirerLesLunettesDeSoleilEtCasquette.
  ///
  /// In fr, this message translates to:
  /// **'Retirer les lunettes de soleil et casquette'**
  String get retirerLesLunettesDeSoleilEtCasquette;

  /// No description provided for @telephoneFixe.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone fixe'**
  String get telephoneFixe;

  /// No description provided for @maintenirLappareilAuNiveauDesYeux.
  ///
  /// In fr, this message translates to:
  /// **'Maintenir l\'appareil au niveau des yeux'**
  String get maintenirLappareilAuNiveauDesYeux;

  /// No description provided for @focusVisuel.
  ///
  /// In fr, this message translates to:
  /// **'Focus visuel'**
  String get focusVisuel;

  /// No description provided for @regarderLeCentreDeLecranSansBouger.
  ///
  /// In fr, this message translates to:
  /// **'Regarder le centre de l\'écran sans bouger'**
  String get regarderLeCentreDeLecranSansBouger;

  /// No description provided for @distanceDe40Cm.
  ///
  /// In fr, this message translates to:
  /// **'Distance de 40 cm'**
  String get distanceDe40Cm;

  /// No description provided for @placerLeSmartphoneALongueurDeBras.
  ///
  /// In fr, this message translates to:
  /// **'Placer le smartphone à longueur de bras'**
  String get placerLeSmartphoneALongueurDeBras;

  /// No description provided for @checklistDenvironnement.
  ///
  /// In fr, this message translates to:
  /// **'Checklist d\'Environnement'**
  String get checklistDenvironnement;

  /// No description provided for @score100EnvironnementOptimal.
  ///
  /// In fr, this message translates to:
  /// **'Score : 100% — Environnement Optimal !'**
  String get score100EnvironnementOptimal;

  /// No description provided for @arreteInterministeriel2024.
  ///
  /// In fr, this message translates to:
  /// **'Arrêté Interministériel 2024'**
  String get arreteInterministeriel2024;

  /// No description provided for @conformeALarreteN001mintminsanteFixantLes.
  ///
  /// In fr, this message translates to:
  /// **'Conforme à l\'Arrêté N° 001/MINT/MINSANTE fixant les normes d\'aptitude visuelle minimale pour la conduite des véhicules légers et lourds.'**
  String get conformeALarreteN001mintminsanteFixantLes;

  /// No description provided for @protectionDesDonneesLoi2024.
  ///
  /// In fr, this message translates to:
  /// **'Protection des Données (Loi 2024)'**
  String get protectionDesDonneesLoi2024;

  /// No description provided for @applicationStricteDeLaLoiN2024017Les.
  ///
  /// In fr, this message translates to:
  /// **'Application stricte de la Loi n° 2024/017. Les données de dépistage sont confidentielles, chiffrées (AES-256) et hébergées localement.'**
  String get applicationStricteDeLaLoiN2024017Les;

  /// No description provided for @certificationIaMedicaleIso.
  ///
  /// In fr, this message translates to:
  /// **'Certification IA Médicale ISO'**
  String get certificationIaMedicaleIso;

  /// No description provided for @algorithmesDeVisionParOrdinateurValidesScientifiquement.
  ///
  /// In fr, this message translates to:
  /// **'Algorithmes de vision par ordinateur validés scientifiquement pour la mesure d\'acuité Snellen, vision nocturne et champ visuel.'**
  String get algorithmesDeVisionParOrdinateurValidesScientifiquement;

  /// No description provided for @votreAssistantIntelligentCertifiePourLevaluationVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Votre assistant intelligent certifié pour l\'évaluation visuelle et l\'aptitude médicale des conducteurs.'**
  String get votreAssistantIntelligentCertifiePourLevaluationVisuelle;

  /// No description provided for @iaCamera.
  ///
  /// In fr, this message translates to:
  /// **'IA & Caméra'**
  String get iaCamera;

  /// No description provided for @depistageMedicalParSmartphone.
  ///
  /// In fr, this message translates to:
  /// **'Dépistage Médical par Smartphone'**
  String get depistageMedicalParSmartphone;

  /// No description provided for @caredriveIaUtiliseLaCameraFrontaleDeVotre.
  ///
  /// In fr, this message translates to:
  /// **'CareDrive IA utilise la caméra frontale de votre téléphone pour analyser le regard, la fixation et la posture sans nécessiter d\'équipement lourd d\'ophtalmologie.'**
  String get caredriveIaUtiliseLaCameraFrontaleDeVotre;

  /// No description provided for @t_994DePrecisionDeDetection.
  ///
  /// In fr, this message translates to:
  /// **'99.4% de précision de détection'**
  String get t_994DePrecisionDeDetection;

  /// No description provided for @examensReglementaires.
  ///
  /// In fr, this message translates to:
  /// **'Examens Réglementaires'**
  String get examensReglementaires;

  /// No description provided for @protocolesValidesAcuiteDeLoinSnellen.
  ///
  /// In fr, this message translates to:
  /// **'Protocoles validés : Acuité de loin (Snellen), Vision de près (Parinaud), Champ visuel (MRF), Basse vision, Sensibilité aux couleurs et Résistance à l\'éblouissement.'**
  String get protocolesValidesAcuiteDeLoinSnellen;

  /// No description provided for @dureeTotaleEstimee3A5Minutes.
  ///
  /// In fr, this message translates to:
  /// **'Durée totale estimée : 3 à 5 minutes'**
  String get dureeTotaleEstimee3A5Minutes;

  /// No description provided for @attestationPermis.
  ///
  /// In fr, this message translates to:
  /// **'Attestation Permis'**
  String get attestationPermis;

  /// No description provided for @delivranceMedicaleDirecte.
  ///
  /// In fr, this message translates to:
  /// **'Délivrance Médicale Directe'**
  String get delivranceMedicaleDirecte;

  /// No description provided for @aLIssueDuDepistageObtenezVotre.
  ///
  /// In fr, this message translates to:
  /// **'À l\'issue du dépistage, obtenez votre attestation réglementaire dotée d\'un QR Code sécurisé téléchargeable en PDF pour la préfecture et votre auto-école.'**
  String get aLIssueDuDepistageObtenezVotre;

  /// No description provided for @documentOfficielHorodate.
  ///
  /// In fr, this message translates to:
  /// **'Document officiel horodaté'**
  String get documentOfficielHorodate;

  /// No description provided for @touchezLesCartesPourAutoriserLesAcces.
  ///
  /// In fr, this message translates to:
  /// **'Touchez les cartes pour autoriser les accès requis par l\'application :'**
  String get touchezLesCartesPourAutoriserLesAcces;

  /// No description provided for @optionIndex.
  ///
  /// In fr, this message translates to:
  /// **'Option {index}'**
  String optionIndex(int index);

  /// No description provided for @faitLeDate.
  ///
  /// In fr, this message translates to:
  /// **'Fait le {date}'**
  String faitLeDate(Object date);

  /// No description provided for @telechargerAttestationPdf.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger l\'Attestation PDF'**
  String get telechargerAttestationPdf;

  /// No description provided for @loginSubtitleAcceder.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour accéder à vos tests d\'aptitude visuelle et certificats'**
  String get loginSubtitleAcceder;

  /// No description provided for @statusApteAConduite.
  ///
  /// In fr, this message translates to:
  /// **'APTE À LA CONDUITE'**
  String get statusApteAConduite;

  /// No description provided for @statusAEvaluer.
  ///
  /// In fr, this message translates to:
  /// **'À ÉVALUER'**
  String get statusAEvaluer;

  /// No description provided for @statusEnAttenteDeTest.
  ///
  /// In fr, this message translates to:
  /// **'EN ATTENTE DE TEST'**
  String get statusEnAttenteDeTest;

  /// No description provided for @statusInapteConsultationRequise.
  ///
  /// In fr, this message translates to:
  /// **'INAPTE - CONSULTATION REQUISE'**
  String get statusInapteConsultationRequise;

  /// No description provided for @cameraOk.
  ///
  /// In fr, this message translates to:
  /// **'Caméra OK'**
  String get cameraOk;

  /// No description provided for @cameraChecking.
  ///
  /// In fr, this message translates to:
  /// **'Caméra...'**
  String get cameraChecking;

  /// No description provided for @lumiereBonne.
  ///
  /// In fr, this message translates to:
  /// **'Lumière Bonne'**
  String get lumiereBonne;

  /// No description provided for @eclairageChecking.
  ///
  /// In fr, this message translates to:
  /// **'Éclairage...'**
  String get eclairageChecking;

  /// No description provided for @regardFixe.
  ///
  /// In fr, this message translates to:
  /// **'Regard Fixe'**
  String get regardFixe;

  /// No description provided for @ajustement.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement'**
  String get ajustement;

  /// No description provided for @installezVousConfortablement.
  ///
  /// In fr, this message translates to:
  /// **'Installez-vous confortablement à 40 cm'**
  String get installezVousConfortablement;

  /// No description provided for @reessayer.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get reessayer;

  /// No description provided for @chargementEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Chargement en cours...'**
  String get chargementEnCours;

  /// No description provided for @synchronisationEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation en cours...'**
  String get synchronisationEnCours;

  /// No description provided for @aucuneDonneeDisponible.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée disponible'**
  String get aucuneDonneeDisponible;

  /// No description provided for @uneErreurEstSurvenue.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue'**
  String get uneErreurEstSurvenue;

  /// No description provided for @modeHorsLigneActif.
  ///
  /// In fr, this message translates to:
  /// **'Mode Hors-Ligne Actif'**
  String get modeHorsLigneActif;

  /// No description provided for @operationReussie.
  ///
  /// In fr, this message translates to:
  /// **'Opération réussie'**
  String get operationReussie;

  /// No description provided for @donneesEnregistreesLocablement.
  ///
  /// In fr, this message translates to:
  /// **'Les données sont enregistrées localement et seront synchronisées au retour de la connexion.'**
  String get donneesEnregistreesLocablement;

  /// No description provided for @veuillezVerifierConnexionReseau.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez vérifier votre connexion réseau ou réorganiser votre demande.'**
  String get veuillezVerifierConnexionReseau;

  /// No description provided for @fixezCroixRougeEblouissement.
  ///
  /// In fr, this message translates to:
  /// **'Fixez la croix rouge centrale pendant la séquence d\'éblouissement.'**
  String get fixezCroixRougeEblouissement;

  /// No description provided for @indiquezOrientationESnellen.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez l\'orientation du E de Snellen.'**
  String get indiquezOrientationESnellen;

  /// No description provided for @testVisionDePresCachezOeil.
  ///
  /// In fr, this message translates to:
  /// **'Test de vision de près. Cachez votre œil {eye} et lisez le texte affiché à 30 centimètres.'**
  String testVisionDePresCachezOeil(String eye);

  /// No description provided for @fixezLaCroixRougeEn.
  ///
  /// In fr, this message translates to:
  /// **'Fixez la croix rouge en {corner}.'**
  String fixezLaCroixRougeEn(String corner);

  /// No description provided for @testVisionCouleursConsigne.
  ///
  /// In fr, this message translates to:
  /// **'Test de vision des couleurs. Quelle est la couleur du signal lumineux affiché ?'**
  String get testVisionCouleursConsigne;

  /// No description provided for @testAcuiteCachezOeilGauche.
  ///
  /// In fr, this message translates to:
  /// **'Test d\'acuité visuelle. Cachez votre œil gauche et lisez la lettre affichée.'**
  String get testAcuiteCachezOeilGauche;

  /// No description provided for @cachezVotreOeilEtLisez.
  ///
  /// In fr, this message translates to:
  /// **'Cachez votre œil {eye} et {hint}'**
  String cachezVotreOeilEtLisez(String eye, String hint);

  /// No description provided for @lowVisionVoiceInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Palier 1 non atteint. Épreuve de basse vision pour l\'{eye}. {subtitle}'**
  String lowVisionVoiceInstruction(String eye, String subtitle);

  /// No description provided for @calibrationOculaireConsigne.
  ///
  /// In fr, this message translates to:
  /// **'Calibration oculaire. Fixez le cercle rouge du regard sans tourner la tête, puis appuyez dessus.'**
  String get calibrationOculaireConsigne;

  /// No description provided for @calibrationOculaireTermineeSucces.
  ///
  /// In fr, this message translates to:
  /// **'Calibration oculaire terminée avec succès.'**
  String get calibrationOculaireTermineeSucces;

  /// No description provided for @veuillezRegarderLaLettreAuCentre.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez regarder la lettre au centre de l\'écran.'**
  String get veuillezRegarderLaLettreAuCentre;

  /// No description provided for @pdfRepubliqueCameroun.
  ///
  /// In fr, this message translates to:
  /// **'RÉPUBLIQUE DU CAMEROUN'**
  String get pdfRepubliqueCameroun;

  /// No description provided for @pdfDeviseCameroun.
  ///
  /// In fr, this message translates to:
  /// **'Paix — Travail — Patrie'**
  String get pdfDeviseCameroun;

  /// No description provided for @pdfFooterText.
  ///
  /// In fr, this message translates to:
  /// **'CareDrive-AI — Dépistage visuel réglementaire assisté par IA · Rapport généré le {date} à {time} · Page {page}/{total}'**
  String pdfFooterText(String date, String time, int page, int total);

  /// No description provided for @pdfCertificatAptitudeVisuelleTitle.
  ///
  /// In fr, this message translates to:
  /// **'CERTIFICAT D\'APTITUDE VISUELLE'**
  String get pdfCertificatAptitudeVisuelleTitle;

  /// No description provided for @pdfRefArrete.
  ///
  /// In fr, this message translates to:
  /// **'Réf. Arrêté N° 001/MINT/MINSANTE du 15/01/2024'**
  String get pdfRefArrete;

  /// No description provided for @pdfIdentiteCandidatTitle.
  ///
  /// In fr, this message translates to:
  /// **'1. Identité du candidat'**
  String get pdfIdentiteCandidatTitle;

  /// No description provided for @pdfNumCni.
  ///
  /// In fr, this message translates to:
  /// **'N° CNI'**
  String get pdfNumCni;

  /// No description provided for @pdfNom.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get pdfNom;

  /// No description provided for @pdfPrenom.
  ///
  /// In fr, this message translates to:
  /// **'Prénom(s)'**
  String get pdfPrenom;

  /// No description provided for @pdfDateDeNaissance.
  ///
  /// In fr, this message translates to:
  /// **'Date de naissance'**
  String get pdfDateDeNaissance;

  /// No description provided for @pdfSexe.
  ///
  /// In fr, this message translates to:
  /// **'Sexe'**
  String get pdfSexe;

  /// No description provided for @pdfRegion.
  ///
  /// In fr, this message translates to:
  /// **'Région'**
  String get pdfRegion;

  /// No description provided for @pdfNumPermis.
  ///
  /// In fr, this message translates to:
  /// **'N° permis'**
  String get pdfNumPermis;

  /// No description provided for @pdfClasseVisee.
  ///
  /// In fr, this message translates to:
  /// **'Classe visée'**
  String get pdfClasseVisee;

  /// No description provided for @pdfCorrectionOptique.
  ///
  /// In fr, this message translates to:
  /// **'Correction optique'**
  String get pdfCorrectionOptique;

  /// No description provided for @pdfOuiLunettesLentilles.
  ///
  /// In fr, this message translates to:
  /// **'Oui (lunettes / lentilles)'**
  String get pdfOuiLunettesLentilles;

  /// No description provided for @pdfNon.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get pdfNon;

  /// No description provided for @pdfOui.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get pdfOui;

  /// No description provided for @pdfOeilUniqueMonophtalmie.
  ///
  /// In fr, this message translates to:
  /// **'Œil unique (monophtalmie)'**
  String get pdfOeilUniqueMonophtalmie;

  /// No description provided for @pdfResultatsEpreuvesTitle.
  ///
  /// In fr, this message translates to:
  /// **'2. Résultats des épreuves'**
  String get pdfResultatsEpreuvesTitle;

  /// No description provided for @pdfDateExamen.
  ///
  /// In fr, this message translates to:
  /// **'Date de l\'examen'**
  String get pdfDateExamen;

  /// No description provided for @pdfDistanceTravail.
  ///
  /// In fr, this message translates to:
  /// **'Distance de travail'**
  String get pdfDistanceTravail;

  /// No description provided for @pdfAcuiteVisuelleOd.
  ///
  /// In fr, this message translates to:
  /// **'Acuité visuelle OD'**
  String get pdfAcuiteVisuelleOd;

  /// No description provided for @pdfAcuiteVisuelleOg.
  ///
  /// In fr, this message translates to:
  /// **'Acuité visuelle OG'**
  String get pdfAcuiteVisuelleOg;

  /// No description provided for @pdfBasseVisionOd.
  ///
  /// In fr, this message translates to:
  /// **'Basse vision OD'**
  String get pdfBasseVisionOd;

  /// No description provided for @pdfBasseVisionOg.
  ///
  /// In fr, this message translates to:
  /// **'Basse vision OG'**
  String get pdfBasseVisionOg;

  /// No description provided for @pdfVisionDePresOd.
  ///
  /// In fr, this message translates to:
  /// **'Vision de près OD (Parinaud 2)'**
  String get pdfVisionDePresOd;

  /// No description provided for @pdfVisionDePresOg.
  ///
  /// In fr, this message translates to:
  /// **'Vision de près OG (Parinaud 2)'**
  String get pdfVisionDePresOg;

  /// No description provided for @pdfChampVisuelOd.
  ///
  /// In fr, this message translates to:
  /// **'Champ visuel OD'**
  String get pdfChampVisuelOd;

  /// No description provided for @pdfChampVisuelOg.
  ///
  /// In fr, this message translates to:
  /// **'Champ visuel OG'**
  String get pdfChampVisuelOg;

  /// No description provided for @pdfVisionDesCouleurs.
  ///
  /// In fr, this message translates to:
  /// **'Vision des couleurs'**
  String get pdfVisionDesCouleurs;

  /// No description provided for @pdfEblouissementTrMoyen.
  ///
  /// In fr, this message translates to:
  /// **'Éblouissement — TR moyen'**
  String get pdfEblouissementTrMoyen;

  /// No description provided for @pdfAlertesRecadrage.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de recadrage'**
  String get pdfAlertesRecadrage;

  /// No description provided for @pdfReussie.
  ///
  /// In fr, this message translates to:
  /// **'Réussie'**
  String get pdfReussie;

  /// No description provided for @pdfEchec.
  ///
  /// In fr, this message translates to:
  /// **'Échec'**
  String get pdfEchec;

  /// No description provided for @pdfConservee.
  ///
  /// In fr, this message translates to:
  /// **'PL / CD≥3 / MD — conservée'**
  String get pdfConservee;

  /// No description provided for @pdfNonConservee.
  ///
  /// In fr, this message translates to:
  /// **'Non conservée'**
  String get pdfNonConservee;

  /// No description provided for @pdfDecisionTitle.
  ///
  /// In fr, this message translates to:
  /// **'3. Décision'**
  String get pdfDecisionTitle;

  /// No description provided for @pdfVerdictReglementaire.
  ///
  /// In fr, this message translates to:
  /// **'VERDICT RÉGLEMENTAIRE : '**
  String get pdfVerdictReglementaire;

  /// No description provided for @pdfReferencesReglementairesTitle.
  ///
  /// In fr, this message translates to:
  /// **'4. Références réglementaires'**
  String get pdfReferencesReglementairesTitle;

  /// No description provided for @pdfLegalRef1.
  ///
  /// In fr, this message translates to:
  /// **'Arrêté N° 001/MINT/MINSANTE du 15 janvier 2024 portant conditions d\'aptitude visuelle à la conduite au Cameroun.'**
  String get pdfLegalRef1;

  /// No description provided for @pdfLegalRef2.
  ///
  /// In fr, this message translates to:
  /// **'Loi n° 2024/017 du 23 décembre 2024 fixant le régime de la protection des données à caractère personnel (consentement art. 41, minimisation art. 13-14, opposition au profilage art. 44).'**
  String get pdfLegalRef2;

  /// No description provided for @pdfLegalRef3.
  ///
  /// In fr, this message translates to:
  /// **'Loi n° 2010/012 du 21 décembre 2010 relative à la cybersécurité et à la protection des données au Cameroun.'**
  String get pdfLegalRef3;

  /// No description provided for @pdfDisclaimer.
  ///
  /// In fr, this message translates to:
  /// **'Document généré par le dépistage visuel assisté par IA CareDrive-AI. Les données à caractère personnel sont traitées conformément à la Loi n° 2024/017 (consentement art. 41). L\'opposition au profilage (art. 44) peut être exercée à tout moment auprès de l\'agent.'**
  String get pdfDisclaimer;

  /// No description provided for @pdfNomDuCandidat.
  ///
  /// In fr, this message translates to:
  /// **'Nom du candidat : {name}'**
  String pdfNomDuCandidat(String name);

  /// No description provided for @pdfSignatureCandidat.
  ///
  /// In fr, this message translates to:
  /// **'Signature du candidat'**
  String get pdfSignatureCandidat;

  /// No description provided for @pdfAgentMedecinHabilite.
  ///
  /// In fr, this message translates to:
  /// **'Agent / médecin habilité'**
  String get pdfAgentMedecinHabilite;

  /// No description provided for @pdfSignatureEtCachetAutorite.
  ///
  /// In fr, this message translates to:
  /// **'Signature et cachet de l\'autorité'**
  String get pdfSignatureEtCachetAutorite;

  /// No description provided for @logsAuditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Logs d\'Audit IA & Anti-Triche (Loi 2024/017)'**
  String get logsAuditTitle;

  /// No description provided for @ppiEtalonneSucces.
  ///
  /// In fr, this message translates to:
  /// **'PPI étalonné avec succès : {ppi}'**
  String ppiEtalonneSucces(String ppi);

  /// No description provided for @rapportPdfGenere.
  ///
  /// In fr, this message translates to:
  /// **'Rapport PDF généré : {path}'**
  String rapportPdfGenere(String path);

  /// No description provided for @faitLeDateSimple.
  ///
  /// In fr, this message translates to:
  /// **'Fait le {date}'**
  String faitLeDateSimple(String date);

  /// No description provided for @delivreLeDateSimple.
  ///
  /// In fr, this message translates to:
  /// **'Délivré le {date}'**
  String delivreLeDateSimple(String date);

  /// No description provided for @orientationHaut.
  ///
  /// In fr, this message translates to:
  /// **'Haut'**
  String get orientationHaut;

  /// No description provided for @orientationBas.
  ///
  /// In fr, this message translates to:
  /// **'Bas'**
  String get orientationBas;

  /// No description provided for @orientationGauche.
  ///
  /// In fr, this message translates to:
  /// **'Gauche'**
  String get orientationGauche;

  /// No description provided for @orientationDroite.
  ///
  /// In fr, this message translates to:
  /// **'Droite'**
  String get orientationDroite;

  /// No description provided for @angleHautGauche.
  ///
  /// In fr, this message translates to:
  /// **'Haut-Gauche'**
  String get angleHautGauche;

  /// No description provided for @angleHautDroit.
  ///
  /// In fr, this message translates to:
  /// **'Haut-Droit'**
  String get angleHautDroit;

  /// No description provided for @angleBasGauche.
  ///
  /// In fr, this message translates to:
  /// **'Bas-Gauche'**
  String get angleBasGauche;

  /// No description provided for @angleBasDroit.
  ///
  /// In fr, this message translates to:
  /// **'Bas-Droit'**
  String get angleBasDroit;

  /// No description provided for @centre.
  ///
  /// In fr, this message translates to:
  /// **'Centre'**
  String get centre;

  /// No description provided for @reponseCorrecte.
  ///
  /// In fr, this message translates to:
  /// **'Réponse correcte !'**
  String get reponseCorrecte;

  /// No description provided for @reponseIncorrecte.
  ///
  /// In fr, this message translates to:
  /// **'Réponse incorrecte'**
  String get reponseIncorrecte;

  /// No description provided for @nonRien.
  ///
  /// In fr, this message translates to:
  /// **'Non, rien'**
  String get nonRien;

  /// No description provided for @oeilDroitLabel.
  ///
  /// In fr, this message translates to:
  /// **'Œil Droit'**
  String get oeilDroitLabel;

  /// No description provided for @oeilGaucheLabel.
  ///
  /// In fr, this message translates to:
  /// **'Œil Gauche'**
  String get oeilGaucheLabel;

  /// No description provided for @consentementLegalVoiceInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Consentement légal. Veuillez prendre connaissance des règles de protection des données, puis validez pour commencer le dépistage.'**
  String get consentementLegalVoiceInstruction;

  /// No description provided for @fiabiliteLabelFormat.
  ///
  /// In fr, this message translates to:
  /// **'Fiabilité : {label}'**
  String fiabiliteLabelFormat(String label);

  /// No description provided for @bilanFatigueVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Bilan Fatigue Visuelle'**
  String get bilanFatigueVisuelle;

  /// No description provided for @testVocalWhisperEtLecture.
  ///
  /// In fr, this message translates to:
  /// **'Test Vocal Whisper & Lecture'**
  String get testVocalWhisperEtLecture;

  /// No description provided for @passerAlaDetectionDesAnomalies.
  ///
  /// In fr, this message translates to:
  /// **'Passer à la détection des anomalies'**
  String get passerAlaDetectionDesAnomalies;

  /// No description provided for @demarrerLenregistrementVocal.
  ///
  /// In fr, this message translates to:
  /// **'DÉMARRER L\'ENREGISTREMENT VOCAL'**
  String get demarrerLenregistrementVocal;

  /// No description provided for @phase2Sur2.
  ///
  /// In fr, this message translates to:
  /// **'Phase 2/2 : Cliquez sur les mots contenant des anomalies ou erreurs d\'orthographe ({count} sélectionné(s)).'**
  String phase2Sur2(Object count);

  /// No description provided for @validerEtObtenirLeBilanComplet.
  ///
  /// In fr, this message translates to:
  /// **'Valider & Obtenir le Bilan Complet'**
  String get validerEtObtenirLeBilanComplet;

  /// No description provided for @texteALireSurLecran.
  ///
  /// In fr, this message translates to:
  /// **'Texte à lire sur l\'écran :'**
  String get texteALireSurLecran;

  /// No description provided for @appuyezPourStopperEtAnalyserAvecWhisper.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez pour stopper & analyser avec Whisper'**
  String get appuyezPourStopperEtAnalyserAvecWhisper;

  /// No description provided for @appuyezSurLeMicroPourDemarrerLaDictee.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur le micro pour démarrer la dictée'**
  String get appuyezSurLeMicroPourDemarrerLaDictee;

  /// No description provided for @whisperIaAnalyseLacoustiqueEtConvertitVotreVoixEnTexte.
  ///
  /// In fr, this message translates to:
  /// **'Whisper IA analyse l\'acoustique et convertit votre voix en texte.'**
  String get whisperIaAnalyseLacoustiqueEtConvertitVotreVoixEnTexte;

  /// No description provided for @resultatWhisperApi.
  ///
  /// In fr, this message translates to:
  /// **'Résultat Whisper API'**
  String get resultatWhisperApi;

  /// No description provided for @resultatWhisperIa.
  ///
  /// In fr, this message translates to:
  /// **'Résultat Whisper IA'**
  String get resultatWhisperIa;

  /// No description provided for @vitesseSpecifique.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse Spécifique'**
  String get vitesseSpecifique;

  /// No description provided for @sensibiliteAuContraste.
  ///
  /// In fr, this message translates to:
  /// **'Sensibilité au Contraste'**
  String get sensibiliteAuContraste;

  /// No description provided for @vitesseVocaleEtWhisperStt.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse Vocale & Whisper STT'**
  String get vitesseVocaleEtWhisperStt;

  /// No description provided for @syntheseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Synthèse :'**
  String get syntheseTitle;

  /// No description provided for @recommandationIaTitle.
  ///
  /// In fr, this message translates to:
  /// **'Recommandation IA :'**
  String get recommandationIaTitle;

  /// No description provided for @consulterLattestationDeFatigue.
  ///
  /// In fr, this message translates to:
  /// **'Consulter l\'Attestation de Fatigue'**
  String get consulterLattestationDeFatigue;

  /// No description provided for @motsCardLabel.
  ///
  /// In fr, this message translates to:
  /// **'{count} mots'**
  String motsCardLabel(Object count);

  /// No description provided for @enregistrementEnCoursUpper.
  ///
  /// In fr, this message translates to:
  /// **'ENREGISTREMENT EN COURS...'**
  String get enregistrementEnCoursUpper;

  /// No description provided for @dictaphoneVocalUpper.
  ///
  /// In fr, this message translates to:
  /// **'DICTAPHONE VOCAL'**
  String get dictaphoneVocalUpper;

  /// No description provided for @captureDeLenregistrementVocal.
  ///
  /// In fr, this message translates to:
  /// **'Capture de l\'enregistrement vocal...'**
  String get captureDeLenregistrementVocal;

  /// No description provided for @envoiALiaWhisperPourTranscription.
  ///
  /// In fr, this message translates to:
  /// **'Envoi à l\'IA Whisper pour transcription...'**
  String get envoiALiaWhisperPourTranscription;

  /// No description provided for @alignementEtComparaisonOrthographique.
  ///
  /// In fr, this message translates to:
  /// **'Alignement & Comparaison orthographique...'**
  String get alignementEtComparaisonOrthographique;

  /// No description provided for @motsCorrects.
  ///
  /// In fr, this message translates to:
  /// **'Mots Corrects'**
  String get motsCorrects;

  /// No description provided for @motsParMinuteSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Mots par minute'**
  String get motsParMinuteSubtitle;

  /// No description provided for @omisSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'{count} omis'**
  String omisSubtitle(Object count);

  /// No description provided for @precisionPercentage.
  ///
  /// In fr, this message translates to:
  /// **'{accuracy}% Précision'**
  String precisionPercentage(Object accuracy);

  /// No description provided for @seuilCffFusionLumineuse.
  ///
  /// In fr, this message translates to:
  /// **'Seuil CFF (Fusion Lumineuse)'**
  String get seuilCffFusionLumineuse;

  /// No description provided for @sensibiliteAuContrasteLandolt.
  ///
  /// In fr, this message translates to:
  /// **'Sensibilité au Contraste (Landolt)'**
  String get sensibiliteAuContrasteLandolt;

  /// No description provided for @resultatsDeLevaluation.
  ///
  /// In fr, this message translates to:
  /// **'Résultats de l\'évaluation'**
  String get resultatsDeLevaluation;

  /// No description provided for @testEffectuePourCandidateClass.
  ///
  /// In fr, this message translates to:
  /// **'Test effectué pour {name}{licenseClassInfo}'**
  String testEffectuePourCandidateClass(Object licenseClassInfo, Object name);

  /// No description provided for @acuiteVisuelleOdTitle.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle OD'**
  String get acuiteVisuelleOdTitle;

  /// No description provided for @acuiteVisuelleOgTitle.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle OG'**
  String get acuiteVisuelleOgTitle;

  /// No description provided for @basseVisionOdTitle.
  ///
  /// In fr, this message translates to:
  /// **'Basse Vision OD'**
  String get basseVisionOdTitle;

  /// No description provided for @basseVisionOgTitle.
  ///
  /// In fr, this message translates to:
  /// **'Basse Vision OG'**
  String get basseVisionOgTitle;

  /// No description provided for @visionDesCouleursTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vision des Couleurs'**
  String get visionDesCouleursTitle;

  /// No description provided for @resistanceALeblouissementTitle.
  ///
  /// In fr, this message translates to:
  /// **'Résistance à l\'éblouissement'**
  String get resistanceALeblouissementTitle;

  /// No description provided for @generationDuRapportProgress.
  ///
  /// In fr, this message translates to:
  /// **'Génération du rapport…'**
  String get generationDuRapportProgress;

  /// No description provided for @telechargerLeRapportPdfButton.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger le rapport PDF'**
  String get telechargerLeRapportPdfButton;

  /// No description provided for @sessionIncompleteExportMessage.
  ///
  /// In fr, this message translates to:
  /// **'Session incomplète : enregistrez le candidat puis répétez le dépistage avant l\'export.'**
  String get sessionIncompleteExportMessage;

  /// No description provided for @rapportPdfGenereMessage.
  ///
  /// In fr, this message translates to:
  /// **'Rapport PDF généré : {path}'**
  String rapportPdfGenereMessage(Object path);

  /// No description provided for @echecDeLexportPdfMessage.
  ///
  /// In fr, this message translates to:
  /// **'Échec de l\'export PDF : {error}'**
  String echecDeLexportPdfMessage(Object error);

  /// No description provided for @scoreDaptitudeVisuelleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Score d\'Aptitude Visuelle'**
  String get scoreDaptitudeVisuelleTitle;

  /// No description provided for @generationDeLanalyseMedicaleClinique.
  ///
  /// In fr, this message translates to:
  /// **'Génération de l\'analyse médicale clinique…'**
  String get generationDeLanalyseMedicaleClinique;

  /// No description provided for @impactPhysiologiqueAgeEtSexeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Impact Physiologique (Âge & Sexe)'**
  String get impactPhysiologiqueAgeEtSexeTitle;

  /// No description provided for @recommandationsMedicalesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Recommandations Médicales'**
  String get recommandationsMedicalesTitle;

  /// No description provided for @securiteEtRisquesRoutiersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité & Risques Routiers'**
  String get securiteEtRisquesRoutiersTitle;

  /// No description provided for @sexeFormat.
  ///
  /// In fr, this message translates to:
  /// **'Sexe : {gender}'**
  String sexeFormat(Object gender);

  /// No description provided for @permisFormat.
  ///
  /// In fr, this message translates to:
  /// **'Permis : {code}'**
  String permisFormat(Object code);

  /// No description provided for @depistageIncompletTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépistage incomplet'**
  String get depistageIncompletTitle;

  /// No description provided for @aucunResultatTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get aucunResultatTitle;

  /// No description provided for @depistageIncompletSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez commencé un dépistage sans le terminer.\nTerminez toutes les épreuves pour voir vos résultats.'**
  String get depistageIncompletSubtitle;

  /// No description provided for @aucunResultatSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas encore effectué de dépistage visuel.\nLancez un test pour voir vos résultats ici.'**
  String get aucunResultatSubtitle;

  /// No description provided for @recommencerLeDepistageButton.
  ///
  /// In fr, this message translates to:
  /// **'Recommencer le dépistage'**
  String get recommencerLeDepistageButton;

  /// No description provided for @demarrerLeDepistageButton.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer le dépistage'**
  String get demarrerLeDepistageButton;

  /// No description provided for @reussiLabel.
  ///
  /// In fr, this message translates to:
  /// **'Réussi'**
  String get reussiLabel;

  /// No description provided for @echoueLabel.
  ///
  /// In fr, this message translates to:
  /// **'Échoué'**
  String get echoueLabel;

  /// No description provided for @statutApteUpper.
  ///
  /// In fr, this message translates to:
  /// **'APTE'**
  String get statutApteUpper;

  /// No description provided for @statutConditionnelUpper.
  ///
  /// In fr, this message translates to:
  /// **'CONDITIONNEL'**
  String get statutConditionnelUpper;

  /// No description provided for @statutInapteUpper.
  ///
  /// In fr, this message translates to:
  /// **'INAPTE'**
  String get statutInapteUpper;

  /// No description provided for @evaluationVisuelleSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Évaluez avec précision votre acuité visuelle de loin et de près grâce à nos algorithmes d\'IA médicale spécialisée pour les conducteurs.'**
  String get evaluationVisuelleSubtitle;

  /// No description provided for @septTestsCertifiesBadge.
  ///
  /// In fr, this message translates to:
  /// **'7 TESTS CERTIFIÉS'**
  String get septTestsCertifiesBadge;

  /// No description provided for @protocoleMedicalSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Réalisez les épreuves réglementaires : Acuité, Basse vision, Couleurs, Champ visuel et Éblouissement conforme aux exigences nationales.'**
  String get protocoleMedicalSubtitle;

  /// No description provided for @guidageVocalEtAnalyseTempsReel.
  ///
  /// In fr, this message translates to:
  /// **'Guidage Vocal &\nAnalyse Temps Réel'**
  String get guidageVocalEtAnalyseTempsReel;

  /// No description provided for @guidageVocalSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'L\'IA analyse la position de votre visage, la distance et la stabilité de votre regard avec des consignes vocales claires.'**
  String get guidageVocalSubtitle;

  /// No description provided for @rapportMedicalEtCertificatOfficiel.
  ///
  /// In fr, this message translates to:
  /// **'Rapport Médical &\nCertificat Officiel'**
  String get rapportMedicalEtCertificatOfficiel;

  /// No description provided for @rapportMedicalSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Obtenez instantanément votre certificat d\'aptitude visuelle sécurisé avec QR Code, prêt pour vos démarches de permis.'**
  String get rapportMedicalSubtitle;

  /// No description provided for @seConnecterOuDemarrer.
  ///
  /// In fr, this message translates to:
  /// **'Se Connecter / Démarrer'**
  String get seConnecterOuDemarrer;

  /// No description provided for @autorisationsAccordeesAvecSucces.
  ///
  /// In fr, this message translates to:
  /// **'Autorisations accordées avec succès !'**
  String get autorisationsAccordeesAvecSucces;

  /// No description provided for @autorisationsRefusees.
  ///
  /// In fr, this message translates to:
  /// **'Certaines autorisations n\'ont pas été accordées.'**
  String get autorisationsRefusees;

  /// No description provided for @touchezLesOngletsCiDessous.
  ///
  /// In fr, this message translates to:
  /// **'Touchez les onglets ci-dessous pour découvrir chaque pilier de l\'application.'**
  String get touchezLesOngletsCiDessous;

  /// No description provided for @testezLaDetectionDanomalies.
  ///
  /// In fr, this message translates to:
  /// **'Testez la détection d\'anomalies et suivez le guide interactif.'**
  String get testezLaDetectionDanomalies;

  /// No description provided for @connectezVousPourAccederAVosTests.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour accéder à vos tests'**
  String get connectezVousPourAccederAVosTests;

  /// No description provided for @veuillezSaisirVotreNomComplet.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir votre nom complet.'**
  String get veuillezSaisirVotreNomComplet;

  /// No description provided for @veuillezSelectionnerVotreDateDeNaissance.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner votre date de naissance.'**
  String get veuillezSelectionnerVotreDateDeNaissance;

  /// No description provided for @veuillezSaisirUneAdresseEmailValide.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir une adresse e-mail valide (ex: conducteur@exemple.com).'**
  String get veuillezSaisirUneAdresseEmailValide;

  /// No description provided for @leMotDePasseDoitContenirAuMoins8Caracteres.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 8 caractères.'**
  String get leMotDePasseDoitContenirAuMoins8Caracteres;

  /// No description provided for @leMotDePasseComplexiteExigee.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins une majuscule, une minuscule, un chiffre et un caractère spécial.'**
  String get leMotDePasseComplexiteExigee;

  /// No description provided for @veuillezIndiquerUneDateDeNaissanceValide.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez indiquer une date de naissance valide.'**
  String get veuillezIndiquerUneDateDeNaissanceValide;

  /// No description provided for @veuillezSelectionnerVotreSexe.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner votre sexe.'**
  String get veuillezSelectionnerVotreSexe;

  /// No description provided for @veuillezChoisirVotreProfession.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez choisir votre profession.'**
  String get veuillezChoisirVotreProfession;

  /// No description provided for @unCodeOtpAEteEnvoye.
  ///
  /// In fr, this message translates to:
  /// **'Un code OTP à 6 chiffres a été envoyé à {email}.'**
  String unCodeOtpAEteEnvoye(Object email);

  /// No description provided for @codeOtpGenereASaisir.
  ///
  /// In fr, this message translates to:
  /// **'Code OTP généré à saisir : {code}'**
  String codeOtpGenereASaisir(Object code);

  /// No description provided for @serviceEmailNonConfigureNote.
  ///
  /// In fr, this message translates to:
  /// **'(Note: Service e-mail non configuré ou indisponible. Utilisez le code ci-dessus pour valider).'**
  String get serviceEmailNonConfigureNote;

  /// No description provided for @veuillezSaisirLeCodeOtpRecu.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le code OTP à 6 chiffres reçu par e-mail.'**
  String get veuillezSaisirLeCodeOtpRecu;

  /// No description provided for @leCodeOtpSaisiEstIncorrect.
  ///
  /// In fr, this message translates to:
  /// **'Le code OTP saisi est incorrect. Veuillez vérifier votre e-mail.'**
  String get leCodeOtpSaisiEstIncorrect;

  /// No description provided for @erreurLorsDeLaCreationDuProfil.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors de la création du profil : {error}'**
  String erreurLorsDeLaCreationDuProfil(Object error);

  /// No description provided for @historiqueDesDepistagesSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Retrouvez ici la liste de vos examens passés, vos scores d\'aptitude et l\'évolution de vos résultats au fil du temps.'**
  String get historiqueDesDepistagesSubtitle;

  /// No description provided for @passageAuxCertificatsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Passage aux Certificats'**
  String get passageAuxCertificatsTitle;

  /// No description provided for @passageAuxCertificatsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Passez à la page suivante pour consulter et télécharger vos attestations médicales officielles et vos QR Codes.'**
  String get passageAuxCertificatsSubtitle;

  /// No description provided for @ageAnsFormat.
  ///
  /// In fr, this message translates to:
  /// **'Âge: {age} ans'**
  String ageAnsFormat(Object age);

  /// No description provided for @vosResultatsDeDepistageFormat.
  ///
  /// In fr, this message translates to:
  /// **'Vos résultats de dépistage visuel'**
  String get vosResultatsDeDepistageFormat;

  /// No description provided for @demarrerUnDepistageButton.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer un dépistage'**
  String get demarrerUnDepistageButton;

  /// No description provided for @interferenceDetecteeTitle.
  ///
  /// In fr, this message translates to:
  /// **'INTERFÉRENCE DÉTECTÉE'**
  String get interferenceDetecteeTitle;

  /// No description provided for @inclinaisonTetePnp.
  ///
  /// In fr, this message translates to:
  /// **'inclinaison tête (PnP)'**
  String get inclinaisonTetePnp;

  /// No description provided for @varianceDistanceFaceEcran.
  ///
  /// In fr, this message translates to:
  /// **'Variance distance face-écran'**
  String get varianceDistanceFaceEcran;

  /// No description provided for @luminositeAmbianteLabel.
  ///
  /// In fr, this message translates to:
  /// **'Luminosité ambiante'**
  String get luminositeAmbianteLabel;

  /// No description provided for @statutDeConformiteLabel.
  ///
  /// In fr, this message translates to:
  /// **'Statut de conformité'**
  String get statutDeConformiteLabel;

  /// No description provided for @assistantMedicalIaTitle.
  ///
  /// In fr, this message translates to:
  /// **'Assistant Médical IA'**
  String get assistantMedicalIaTitle;

  /// No description provided for @guideInteractifEtapeFormat.
  ///
  /// In fr, this message translates to:
  /// **'GUIDE INTERACTIF — ÉTAPE {current}/{total}'**
  String guideInteractifEtapeFormat(Object current, Object total);

  /// No description provided for @etapeSuivanteButton.
  ///
  /// In fr, this message translates to:
  /// **'→ Étape Suivante'**
  String get etapeSuivanteButton;

  /// No description provided for @certificatDaptitudeVisuelleALaConduiteAutomobile.
  ///
  /// In fr, this message translates to:
  /// **'CERTIFICAT D\'APTITUDE VISUELLE À LA CONDUITE AUTOMOBILE'**
  String get certificatDaptitudeVisuelleALaConduiteAutomobile;

  /// No description provided for @conformeALarreteMinSante.
  ///
  /// In fr, this message translates to:
  /// **'Conforme à l\'Arrêté N° 001/MINT/MINSANTE du 15/01/2024'**
  String get conformeALarreteMinSante;

  /// No description provided for @identiteDuConducteurDepisteSection.
  ///
  /// In fr, this message translates to:
  /// **'1. Identité du Conducteur Dépisté'**
  String get identiteDuConducteurDepisteSection;

  /// No description provided for @syntheseDesEvaluationsCliniquesIaSection.
  ///
  /// In fr, this message translates to:
  /// **'2. Synthèse des Évaluations Cliniques IA'**
  String get syntheseDesEvaluationsCliniquesIaSection;

  /// No description provided for @decisionEtAptitudeReglementaireSection.
  ///
  /// In fr, this message translates to:
  /// **'3. Décision et Aptitude Réglementaire'**
  String get decisionEtAptitudeReglementaireSection;

  /// No description provided for @attestationDevaluationDeLaFatigueVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'ATTESTATION D\'ÉVALUATION DE LA FATIGUE VISUELLE'**
  String get attestationDevaluationDeLaFatigueVisuelle;

  /// No description provided for @identificationDuConducteurSection.
  ///
  /// In fr, this message translates to:
  /// **'1. Identification du Conducteur'**
  String get identificationDuConducteurSection;

  /// No description provided for @indicateursPhysioVisuelsMesuresSection.
  ///
  /// In fr, this message translates to:
  /// **'2. Indicateurs Physio-Visuels Mesurés'**
  String get indicateursPhysioVisuelsMesuresSection;

  /// No description provided for @bilanPostEffortEtAptitudeImmediateSection.
  ///
  /// In fr, this message translates to:
  /// **'3. Bilan Post-Effort & Aptitude Imédiate'**
  String get bilanPostEffortEtAptitudeImmediateSection;

  /// No description provided for @telechargerLattestationPdfButton.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger l\'Attestation PDF'**
  String get telechargerLattestationPdfButton;

  /// No description provided for @telechargerLattestationDeFatiguePdfButton.
  ///
  /// In fr, this message translates to:
  /// **'Télécharger l\'Attestation de Fatigue PDF'**
  String get telechargerLattestationDeFatiguePdfButton;

  /// No description provided for @enAttenteDunDepistageUpper.
  ///
  /// In fr, this message translates to:
  /// **'EN ATTENTE D\'UN DÉPISTAGE'**
  String get enAttenteDunDepistageUpper;

  /// No description provided for @apteALaConduiteUpper.
  ///
  /// In fr, this message translates to:
  /// **'APTE À LA CONDUITE'**
  String get apteALaConduiteUpper;

  /// No description provided for @apteSousConditionsUpper.
  ///
  /// In fr, this message translates to:
  /// **'APTE SOUS CONDITIONS'**
  String get apteSousConditionsUpper;

  /// No description provided for @inapteConsultationRequiseUpper.
  ///
  /// In fr, this message translates to:
  /// **'INAPTE / CONSULTATION REQUISE'**
  String get inapteConsultationRequiseUpper;

  /// No description provided for @examenNonRealiseVeuillezEffectuer.
  ///
  /// In fr, this message translates to:
  /// **'Examen non réalisé. Veuillez effectuer le dépistage visuel complet pour obtenir votre verdict d\'aptitude.'**
  String get examenNonRealiseVeuillezEffectuer;

  /// No description provided for @leConducteurSatisfaitLensembleDesCriteres.
  ///
  /// In fr, this message translates to:
  /// **'Le conducteur satisfait l\'ensemble des critères d\'aptitude visuelle.'**
  String get leConducteurSatisfaitLensembleDesCriteres;

  /// No description provided for @aptitudeSousConditionPortDeVerres.
  ///
  /// In fr, this message translates to:
  /// **'Aptitude sous condition : port de verres correcteurs ou contrôle ophtalmologique recommandé.'**
  String get aptitudeSousConditionPortDeVerres;

  /// No description provided for @controleComplementaireOphtalmologiqueObligatoire.
  ///
  /// In fr, this message translates to:
  /// **'Contrôle complémentaire ophtalmologique obligatoire avant délivrance du permis.'**
  String get controleComplementaireOphtalmologiqueObligatoire;

  /// No description provided for @testDeFatigueNonEffectueUpper.
  ///
  /// In fr, this message translates to:
  /// **'TEST DE FATIGUE NON EFFECTUÉ'**
  String get testDeFatigueNonEffectueUpper;

  /// No description provided for @capaciteVisuelleOptimaleUpper.
  ///
  /// In fr, this message translates to:
  /// **'CAPACITÉ VISUELLE OPTIMALE'**
  String get capaciteVisuelleOptimaleUpper;

  /// No description provided for @fatigueModereePauseConseilleeUpper.
  ///
  /// In fr, this message translates to:
  /// **'FATIGUE MODÉRÉE — PAUSE CONSEILLÉE'**
  String get fatigueModereePauseConseilleeUpper;

  /// No description provided for @fatigueSeverePauseImperativeUpper.
  ///
  /// In fr, this message translates to:
  /// **'FATIGUE SÉVÈRE — PAUSE IMPÉRATIVE'**
  String get fatigueSeverePauseImperativeUpper;

  /// No description provided for @veuillezEffectuerLeTestDeFatigueVisuelle.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez effectuer le test de fatigue visuelle via le tableau de bord pour générer votre bilan.'**
  String get veuillezEffectuerLeTestDeFatigueVisuelle;

  /// No description provided for @aucuneDegradationRetinienneOuAstenopie.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dégradation rétinienne ou asténopie constatée. Vous êtes apte à continuer la conduite.'**
  String get aucuneDegradationRetinienneOuAstenopie;

  /// No description provided for @uneBaisseDeReactiviteVisuelleEstDetectee.
  ///
  /// In fr, this message translates to:
  /// **'Une baisse de réactivité visuelle est détectée. Une pause de 15 minutes est fortement recommandée.'**
  String get uneBaisseDeReactiviteVisuelleEstDetectee;

  /// No description provided for @astenopieSevereEtBaisseCritique.
  ///
  /// In fr, this message translates to:
  /// **'Asténopie sévère et baisse critique d\'attention au volant. Arrêtez le véhicule sur une zone sécurisée.'**
  String get astenopieSevereEtBaisseCritique;

  /// No description provided for @visionIntelligenteIaBadge.
  ///
  /// In fr, this message translates to:
  /// **'VISION INTELLIGENTE IA'**
  String get visionIntelligenteIaBadge;

  /// No description provided for @accompagnementVocalBadge.
  ///
  /// In fr, this message translates to:
  /// **'ACCOMPAGNEMENT VOCAL'**
  String get accompagnementVocalBadge;

  /// No description provided for @attestationQrCodeBadge.
  ///
  /// In fr, this message translates to:
  /// **'ATTESTATION QR CODE'**
  String get attestationQrCodeBadge;

  /// No description provided for @connectezVousSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour accéder à vos tests d\'aptitude visuelle et certificats'**
  String get connectezVousSubtitle;

  /// No description provided for @patientCandidatAuPermis.
  ///
  /// In fr, this message translates to:
  /// **'Patient (Candidat au Permis)'**
  String get patientCandidatAuPermis;

  /// No description provided for @ageEtSexeFormat.
  ///
  /// In fr, this message translates to:
  /// **'Âge : {age} ans • {gender}'**
  String ageEtSexeFormat(Object age, Object gender);

  /// No description provided for @sessionEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Session en cours'**
  String get sessionEnCours;

  /// No description provided for @vosResultatsApparaitrontIci.
  ///
  /// In fr, this message translates to:
  /// **'Vos résultats d\'évaluations visuelles apparaîtront ici dès que vous aurez complété un test.'**
  String get vosResultatsApparaitrontIci;

  /// No description provided for @categorieLicense.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie {code}'**
  String categorieLicense(Object code);

  /// No description provided for @oui.
  ///
  /// In fr, this message translates to:
  /// **'OUI'**
  String get oui;

  /// No description provided for @nonEvalueExamenEnAttente.
  ///
  /// In fr, this message translates to:
  /// **'Non évalué (Examen en attente)'**
  String get nonEvalueExamenEnAttente;

  /// No description provided for @normeParinaud2.
  ///
  /// In fr, this message translates to:
  /// **'Norme Parinaud 2 (P2)'**
  String get normeParinaud2;

  /// No description provided for @champVisuelValeurStandard.
  ///
  /// In fr, this message translates to:
  /// **'135° horizontal (Requis ≥ 120°)'**
  String get champVisuelValeurStandard;

  /// No description provided for @douzeSecondes.
  ///
  /// In fr, this message translates to:
  /// **'12 secondes'**
  String get douzeSecondes;

  /// No description provided for @discriminationFeuxTricoloresOk.
  ///
  /// In fr, this message translates to:
  /// **'Discrimination feux tricolores OK'**
  String get discriminationFeuxTricoloresOk;

  /// No description provided for @nonRealise.
  ///
  /// In fr, this message translates to:
  /// **'Non réalisée'**
  String get nonRealise;

  /// No description provided for @glareTestVoiceInstruction1.
  ///
  /// In fr, this message translates to:
  /// **'Fixez la croix rouge centrale pendant la séquence d\'éblouissement.'**
  String get glareTestVoiceInstruction1;

  /// No description provided for @glareTestVoiceInstruction2.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez l\'orientation du E de Snellen.'**
  String get glareTestVoiceInstruction2;

  /// No description provided for @acuityTestVoiceInstruction1.
  ///
  /// In fr, this message translates to:
  /// **'Test d\'acuité visuelle. Cachez votre œil gauche et lisez la lettre affichée.'**
  String get acuityTestVoiceInstruction1;

  /// No description provided for @lowVisionTestVoiceInstruction.
  ///
  /// In fr, this message translates to:
  /// **'Palier 1 non atteint. Épreuve de basse vision.'**
  String get lowVisionTestVoiceInstruction;

  /// No description provided for @recalculEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Recalcul des métriques d\'aptitude visuelle en cours...'**
  String get recalculEnCours;

  /// No description provided for @auditLogsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Logs d\'Audit IA & Anti-Triche (Loi 2024/017)'**
  String get auditLogsTitle;

  /// No description provided for @totalLogs.
  ///
  /// In fr, this message translates to:
  /// **'Total Logs'**
  String get totalLogs;

  /// No description provided for @conformes.
  ///
  /// In fr, this message translates to:
  /// **'Conformes'**
  String get conformes;

  /// No description provided for @alertesTriche.
  ///
  /// In fr, this message translates to:
  /// **'Alertes Triche'**
  String get alertesTriche;

  /// No description provided for @alertesRegardGaze.
  ///
  /// In fr, this message translates to:
  /// **'Alertes regard hors-champ (Gaze)'**
  String get alertesRegardGaze;

  /// No description provided for @avertissementsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} avertissement(s)'**
  String avertissementsCount(Object count);

  /// No description provided for @statutConforme.
  ///
  /// In fr, this message translates to:
  /// **'CONFORME'**
  String get statutConforme;

  /// No description provided for @statutTestSuspendu.
  ///
  /// In fr, this message translates to:
  /// **'TEST SUSPENDU'**
  String get statutTestSuspendu;

  /// No description provided for @perceptionLumineuseTitle.
  ///
  /// In fr, this message translates to:
  /// **'Perception Lumineuse'**
  String get perceptionLumineuseTitle;

  /// No description provided for @comptageDoigtsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comptage des Doigts'**
  String get comptageDoigtsTitle;

  /// No description provided for @mouvementMainTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement de la Main'**
  String get mouvementMainTitle;

  /// No description provided for @perceptionLumineuseSub.
  ///
  /// In fr, this message translates to:
  /// **'Indiquez si vous voyez une lumière à l\'écran.'**
  String get perceptionLumineuseSub;

  /// No description provided for @comptageDoigtsSub.
  ///
  /// In fr, this message translates to:
  /// **'Combien de doigts voyez-vous ?'**
  String get comptageDoigtsSub;

  /// No description provided for @mouvementMainSub.
  ///
  /// In fr, this message translates to:
  /// **'Dans quelle direction la main se déplace-t-elle ?'**
  String get mouvementMainSub;

  /// No description provided for @voicePromptLumiere.
  ///
  /// In fr, this message translates to:
  /// **'\"Voyez-vous la lumière ?\"'**
  String get voicePromptLumiere;

  /// No description provided for @voicePromptDoigts.
  ///
  /// In fr, this message translates to:
  /// **'\"Combien de doigts ?\"'**
  String get voicePromptDoigts;

  /// No description provided for @voicePromptMain.
  ///
  /// In fr, this message translates to:
  /// **'\"Vers où va la main ?\"'**
  String get voicePromptMain;

  /// No description provided for @palier1EchoueBasseVision.
  ///
  /// In fr, this message translates to:
  /// **'Palier 1 échoué – basse vision : {eye}'**
  String palier1EchoueBasseVision(Object eye);

  /// No description provided for @palier1NonAtteintEpreuve.
  ///
  /// In fr, this message translates to:
  /// **'Palier 1 non atteint. Épreuve de basse vision pour l\'{eye}. {subtitle}'**
  String palier1NonAtteintEpreuve(Object eye, Object subtitle);

  /// No description provided for @derniereSynchroAujourdhui.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro: Aujourd\'hui'**
  String get derniereSynchroAujourdhui;

  /// No description provided for @synchroReussieBroker.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation réussie avec le cloud central (sync-service RabbitMQ)'**
  String get synchroReussieBroker;

  /// No description provided for @echecSynchro.
  ///
  /// In fr, this message translates to:
  /// **'Échec de synchronisation: {error}'**
  String echecSynchro(Object error);

  /// No description provided for @connecteBrokerCloud.
  ///
  /// In fr, this message translates to:
  /// **'Connecté au Broker Cloud'**
  String get connecteBrokerCloud;

  /// No description provided for @kongApiGatewayEnLigne.
  ///
  /// In fr, this message translates to:
  /// **'Kong API Gateway (Port 8000) en ligne'**
  String get kongApiGatewayEnLigne;

  /// No description provided for @stockageLocalIsarSqlite.
  ///
  /// In fr, this message translates to:
  /// **'Stockage local Isar/SQLite actif (CDC PowerSync)'**
  String get stockageLocalIsarSqlite;

  /// No description provided for @elementsEnAttenteSynchro.
  ///
  /// In fr, this message translates to:
  /// **'Éléments en attente de synchro'**
  String get elementsEnAttenteSynchro;

  /// No description provided for @pendingItemsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} élément(s) en attente'**
  String pendingItemsCount(Object count);

  /// No description provided for @politiqueDeRelance.
  ///
  /// In fr, this message translates to:
  /// **'Politique de relance'**
  String get politiqueDeRelance;

  /// No description provided for @repliExponentiel.
  ///
  /// In fr, this message translates to:
  /// **'Repli Exponentiel (Backoff + Gigue)'**
  String get repliExponentiel;

  /// No description provided for @protocoleDeConflit.
  ///
  /// In fr, this message translates to:
  /// **'Protocole de Conflit'**
  String get protocoleDeConflit;

  /// No description provided for @lastWriteWins.
  ///
  /// In fr, this message translates to:
  /// **'Last-Write-Wins (LWW) sur updatedAt'**
  String get lastWriteWins;

  /// No description provided for @canalDeTransport.
  ///
  /// In fr, this message translates to:
  /// **'Canal de Transport'**
  String get canalDeTransport;

  /// No description provided for @testChampVisuelMrf.
  ///
  /// In fr, this message translates to:
  /// **'Test du Champ Visuel (MRF)'**
  String get testChampVisuelMrf;

  /// No description provided for @protocoleCliniqueChampVisuel.
  ///
  /// In fr, this message translates to:
  /// **'Protocole clinique de dépistage du champ visuel. Fixez la croix rouge dans le coin indiqué et appuyez à l\'apparition du stimulus.'**
  String get protocoleCliniqueChampVisuel;

  /// No description provided for @fixezUniquementLaCroix.
  ///
  /// In fr, this message translates to:
  /// **'Fixez uniquement la croix rouge, sans bouger le regard'**
  String get fixezUniquementLaCroix;

  /// No description provided for @appuyezImmediatementPointLumineux.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez immédiatement quand vous détectez un point lumineux'**
  String get appuyezImmediatementPointLumineux;

  /// No description provided for @certainsEssaisSansStimulus.
  ///
  /// In fr, this message translates to:
  /// **'Certains essais ne comportent aucun stimulus (contrôle faux positifs)'**
  String get certainsEssaisSansStimulus;

  /// No description provided for @protocoleRepete4Coins.
  ///
  /// In fr, this message translates to:
  /// **'Le protocole se répète pour les 4 coins afin de cartographier la rétine'**
  String get protocoleRepete4Coins;

  /// No description provided for @testEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Le test est en cours...'**
  String get testEnCours;

  /// No description provided for @tourIndex.
  ///
  /// In fr, this message translates to:
  /// **'Tour {current}/{total}'**
  String tourIndex(Object current, Object total);

  /// No description provided for @cachezOeil.
  ///
  /// In fr, this message translates to:
  /// **'Cachez l\'{eye}'**
  String cachezOeil(Object eye);

  /// No description provided for @conducteursVisionPres.
  ///
  /// In fr, this message translates to:
  /// **'Les conducteurs doivent avoir une vision de près suffisante pour lire les instruments de bord et les panneaux.'**
  String get conducteursVisionPres;

  /// No description provided for @securiteRoutiereVoyants.
  ///
  /// In fr, this message translates to:
  /// **'La sécurité routière exige une observation rapide des voyants et une lecture claire des cartes de navigation.'**
  String get securiteRoutiereVoyants;

  /// No description provided for @testSurOeilCachez.
  ///
  /// In fr, this message translates to:
  /// **'Test sur {eye} — cachez l\'autre œil.'**
  String testSurOeilCachez(Object eye);

  /// No description provided for @lisezLeTexte30cm.
  ///
  /// In fr, this message translates to:
  /// **'Lisez le texte à ~30 cm.'**
  String get lisezLeTexte30cm;

  /// No description provided for @contrasteMinPercu.
  ///
  /// In fr, this message translates to:
  /// **'Contraste min perçu : {percent}%'**
  String contrasteMinPercu(Object percent);

  /// No description provided for @erreursEtTrMoyen.
  ///
  /// In fr, this message translates to:
  /// **'Erreurs : {errors} | TR moyen : {rt} ms'**
  String erreursEtTrMoyen(Object errors, Object rt);

  /// No description provided for @passerAuTestDeLecture.
  ///
  /// In fr, this message translates to:
  /// **'Passer au Test de Lecture'**
  String get passerAuTestDeLecture;

  /// No description provided for @calculRecuperationMaculaire.
  ///
  /// In fr, this message translates to:
  /// **'Calcul de la récupération maculaire...'**
  String get calculRecuperationMaculaire;

  /// No description provided for @testEblouissementEtRecuperation.
  ///
  /// In fr, this message translates to:
  /// **'Test d\'Éblouissement et Récupération Maculaire'**
  String get testEblouissementEtRecuperation;

  /// No description provided for @evaluationCliniqueRemanence.
  ///
  /// In fr, this message translates to:
  /// **'Évaluation clinique de la rémanence visuelle et de la récupération maculaire (TR) après exposition au stimulus éblouissant.'**
  String get evaluationCliniqueRemanence;

  /// No description provided for @fixezLaCroixAuCentre.
  ///
  /// In fr, this message translates to:
  /// **'Fixez la croix rouge au centre du stimulus visuel'**
  String get fixezLaCroixAuCentre;

  /// No description provided for @stimulusVariationsLuminance.
  ///
  /// In fr, this message translates to:
  /// **'Le stimulus subira des variations de luminance, flashs, inversions N/B et séparations RGB'**
  String get stimulusVariationsLuminance;

  /// No description provided for @desEblouissementLisez.
  ///
  /// In fr, this message translates to:
  /// **'Dès l\'éblouissement, lisez l\'orientation du E de Snellen'**
  String get desEblouissementLisez;

  /// No description provided for @appuyezFloucheCorrespondante.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez le plus rapidement possible sur la flèche correspondante sur le pavé tactile'**
  String get appuyezFloucheCorrespondante;

  /// No description provided for @eblouissementCompileTrMoyen.
  ///
  /// In fr, this message translates to:
  /// **'Éblouissement compilé: TR Moyen={seconds}s'**
  String eblouissementCompileTrMoyen(Object seconds);

  /// No description provided for @recuperationOk.
  ///
  /// In fr, this message translates to:
  /// **'· Récupération OK'**
  String get recuperationOk;

  /// No description provided for @recuperationLente.
  ///
  /// In fr, this message translates to:
  /// **'· Récupération lente (>30s)'**
  String get recuperationLente;

  /// No description provided for @expositionEblouissement.
  ///
  /// In fr, this message translates to:
  /// **'Exposition Éblouissement — {time}'**
  String expositionEblouissement(Object time);

  /// No description provided for @essaiNumber.
  ///
  /// In fr, this message translates to:
  /// **'Essai {current} / {total}'**
  String essaiNumber(Object current, Object total);

  /// No description provided for @pretLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prêt'**
  String get pretLabel;

  /// No description provided for @appuyezSurDemarrer.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez sur\nDémarrer'**
  String get appuyezSurDemarrer;

  /// No description provided for @demarrerCetEssai.
  ///
  /// In fr, this message translates to:
  /// **'Démarrer cet essai'**
  String get demarrerCetEssai;

  /// No description provided for @jApercoisLeClignotement.
  ///
  /// In fr, this message translates to:
  /// **'J\'aperçois le Clignotement !'**
  String get jApercoisLeClignotement;

  /// No description provided for @seuilCapture.
  ///
  /// In fr, this message translates to:
  /// **'Seuil capturé : {freq} Hz'**
  String seuilCapture(Object freq);

  /// No description provided for @essaiSuivant.
  ///
  /// In fr, this message translates to:
  /// **'Essai Suivant'**
  String get essaiSuivant;

  /// No description provided for @passerAuTestContraste.
  ///
  /// In fr, this message translates to:
  /// **'Passer au Test de Contraste'**
  String get passerAuTestContraste;

  /// No description provided for @plaquezUnRubanAAmesurer.
  ///
  /// In fr, this message translates to:
  /// **'Plaquez un ruban à mesurer ou une règle physique sur l\'écran pour ajuster le curseur à exactement 10 cm.'**
  String get plaquezUnRubanAAmesurer;

  /// No description provided for @regleVirtuelle.
  ///
  /// In fr, this message translates to:
  /// **'Règle Virtuelle'**
  String get regleVirtuelle;

  /// No description provided for @ppiDetectePar.
  ///
  /// In fr, this message translates to:
  /// **'PPI Détecté par l\'OS'**
  String get ppiDetectePar;

  /// No description provided for @ppiEtalonne.
  ///
  /// In fr, this message translates to:
  /// **'PPI Étalonné (Matériel)'**
  String get ppiEtalonne;

  /// No description provided for @precisionOptotype.
  ///
  /// In fr, this message translates to:
  /// **'Précision Optotype'**
  String get precisionOptotype;

  /// No description provided for @modereeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Modérée'**
  String get modereeLabel;

  /// No description provided for @etalonnageEtContinuer.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer l\'étalonnage et Continuer'**
  String get etalonnageEtContinuer;

  /// No description provided for @regardezEnHautAGauche.
  ///
  /// In fr, this message translates to:
  /// **'Regardez en haut à gauche'**
  String get regardezEnHautAGauche;

  /// No description provided for @regardezEnHautADroite.
  ///
  /// In fr, this message translates to:
  /// **'Regardez en haut à droite'**
  String get regardezEnHautADroite;

  /// No description provided for @regardezEnBasAGauche.
  ///
  /// In fr, this message translates to:
  /// **'Regardez en bas à gauche'**
  String get regardezEnBasAGauche;

  /// No description provided for @regardezEnBasADroite.
  ///
  /// In fr, this message translates to:
  /// **'Regardez en bas à droite'**
  String get regardezEnBasADroite;

  /// No description provided for @antiTricheMediaPipeIrisPret.
  ///
  /// In fr, this message translates to:
  /// **'MediaPipe Iris anti-triche calibré et prêt.'**
  String get antiTricheMediaPipeIrisPret;

  /// No description provided for @fixezLeCercleRouge.
  ///
  /// In fr, this message translates to:
  /// **'Fixez le cercle rouge du regard sans tourner la tête, puis appuyez dessus.'**
  String get fixezLeCercleRouge;

  /// No description provided for @apte.
  ///
  /// In fr, this message translates to:
  /// **'APTE / CONFORME'**
  String get apte;

  /// No description provided for @conditionnel.
  ///
  /// In fr, this message translates to:
  /// **'CONDITIONNEL'**
  String get conditionnel;

  /// No description provided for @inapte.
  ///
  /// In fr, this message translates to:
  /// **'INAPTE / NON CONFORME'**
  String get inapte;

  /// No description provided for @synchroniserMaintenant.
  ///
  /// In fr, this message translates to:
  /// **'Forcer la Synchronisation Maintenant'**
  String get synchroniserMaintenant;

  /// No description provided for @jeVousEcoute.
  ///
  /// In fr, this message translates to:
  /// **'Je vous écoute...'**
  String get jeVousEcoute;

  /// No description provided for @appuyezPourParler.
  ///
  /// In fr, this message translates to:
  /// **'Appuyez pour parler'**
  String get appuyezPourParler;

  /// No description provided for @oeilDroitOdCachezLoeilGauche.
  ///
  /// In fr, this message translates to:
  /// **'Œil Droit (OD) — Cachez l\'œil gauche'**
  String get oeilDroitOdCachezLoeilGauche;

  /// No description provided for @oeilGaucheOgCachezLoeilDroit.
  ///
  /// In fr, this message translates to:
  /// **'Œil Gauche (OG) — Cachez l\'œil droit'**
  String get oeilGaucheOgCachezLoeilDroit;

  /// No description provided for @nomEtPrenomLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom et Prénom :'**
  String get nomEtPrenomLabel;

  /// No description provided for @nCniPasseportLabel.
  ///
  /// In fr, this message translates to:
  /// **'N° CNI / Passeport :'**
  String get nCniPasseportLabel;

  /// No description provided for @permisDeConduireViseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Permis de conduire visé :'**
  String get permisDeConduireViseLabel;

  /// No description provided for @portDeVerresCorrecteursLabel.
  ///
  /// In fr, this message translates to:
  /// **'Port de verres correcteurs :'**
  String get portDeVerresCorrecteursLabel;

  /// No description provided for @acuiteVisuelleBinoculaireAvLabel.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle Binoculaire (AV) :'**
  String get acuiteVisuelleBinoculaireAvLabel;

  /// No description provided for @visionBinoculaireDePresVpLabel.
  ///
  /// In fr, this message translates to:
  /// **'Vision Binoculaire de Près (VP) :'**
  String get visionBinoculaireDePresVpLabel;

  /// No description provided for @champVisuelPeripheriqueCvLabel.
  ///
  /// In fr, this message translates to:
  /// **'Champ Visuel Périphérique (CV) :'**
  String get champVisuelPeripheriqueCvLabel;

  /// No description provided for @tempsDeRecuperationEblouissementLabel.
  ///
  /// In fr, this message translates to:
  /// **'Temps de Récupération Éblouissement (TR) :'**
  String get tempsDeRecuperationEblouissementLabel;

  /// No description provided for @visionChromatiqueIshiharaLabel.
  ///
  /// In fr, this message translates to:
  /// **'Vision Chromatique (Ishihara) :'**
  String get visionChromatiqueIshiharaLabel;

  /// No description provided for @preparationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Préparation'**
  String get preparationLabel;

  /// No description provided for @attestationMedicaleReglementaire.
  ///
  /// In fr, this message translates to:
  /// **'Attestation Médicale Réglementaire'**
  String get attestationMedicaleReglementaire;

  /// No description provided for @qrCodeInfalsifiable.
  ///
  /// In fr, this message translates to:
  /// **'QR Code Infalsifiable'**
  String get qrCodeInfalsifiable;

  /// No description provided for @passageAuProfil.
  ///
  /// In fr, this message translates to:
  /// **'Passage au Profil'**
  String get passageAuProfil;

  /// No description provided for @reecouterLaConsigne.
  ///
  /// In fr, this message translates to:
  /// **'Réécouter la consigne'**
  String get reecouterLaConsigne;

  /// No description provided for @retourAuxTestsVisuels.
  ///
  /// In fr, this message translates to:
  /// **'Retour aux Tests Visuels'**
  String get retourAuxTestsVisuels;

  /// No description provided for @syntheseCliniqueDepistage.
  ///
  /// In fr, this message translates to:
  /// **'Synthèse Clinique Dépistage'**
  String get syntheseCliniqueDepistage;

  /// No description provided for @interrompreLeTest.
  ///
  /// In fr, this message translates to:
  /// **'Interrompre le test'**
  String get interrompreLeTest;

  /// No description provided for @acuiteVisuelleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Acuité Visuelle'**
  String get acuiteVisuelleTitle;

  /// No description provided for @visionDePresP2Title.
  ///
  /// In fr, this message translates to:
  /// **'Vision de Près (P2)'**
  String get visionDePresP2Title;

  /// No description provided for @champVisuelTitle.
  ///
  /// In fr, this message translates to:
  /// **'Champ Visuel'**
  String get champVisuelTitle;

  /// No description provided for @generationDuDocumentPdfEnCours.
  ///
  /// In fr, this message translates to:
  /// **'Génération du document PDF en cours...'**
  String get generationDuDocumentPdfEnCours;

  /// No description provided for @certificatSauvegardeDansVosTelechargements.
  ///
  /// In fr, this message translates to:
  /// **'Certificat sauvegardé dans vos Téléchargements :\n{path}'**
  String certificatSauvegardeDansVosTelechargements(String path);

  /// No description provided for @certificatEnregistre.
  ///
  /// In fr, this message translates to:
  /// **'Certificat enregistré : {path}'**
  String certificatEnregistre(String path);

  /// No description provided for @erreurLorsDuTelechargement.
  ///
  /// In fr, this message translates to:
  /// **'Erreur lors du téléchargement : {error}'**
  String erreurLorsDuTelechargement(String error);

  /// No description provided for @positionDeFixation.
  ///
  /// In fr, this message translates to:
  /// **'Position de fixation'**
  String get positionDeFixation;

  /// No description provided for @fixezLaCroixRougeCoinEcran.
  ///
  /// In fr, this message translates to:
  /// **'Fixez la croix rouge qui va apparaître dans le coin d\'écran.'**
  String get fixezLaCroixRougeCoinEcran;

  /// No description provided for @epreuveAcuiteVisuelleIa.
  ///
  /// In fr, this message translates to:
  /// **'Épreuve d\'Acuité Visuelle IA'**
  String get epreuveAcuiteVisuelleIa;

  /// No description provided for @testAcuiteFormat.
  ///
  /// In fr, this message translates to:
  /// **'Test Acuité : {eye}'**
  String testAcuiteFormat(String eye);

  /// No description provided for @prononcezLaLettreAHauteVoix.
  ///
  /// In fr, this message translates to:
  /// **'Prononcez la lettre à haute voix'**
  String get prononcezLaLettreAHauteVoix;

  /// No description provided for @reculezJusquaCm.
  ///
  /// In fr, this message translates to:
  /// **'Reculez jusqu\'à {dist} cm'**
  String reculezJusquaCm(String dist);

  /// No description provided for @expositionEblouissementFormat.
  ///
  /// In fr, this message translates to:
  /// **'Exposition Éblouissement — {time}'**
  String expositionEblouissementFormat(String time);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
