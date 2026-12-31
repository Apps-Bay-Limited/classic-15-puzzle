// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Puzzle Classique 15';

  @override
  String get close => 'FERMER';

  @override
  String tileLabel(String number) {
    return 'Tuile $number';
  }

  @override
  String get emptyTileLabel => 'Case vide';

  @override
  String get hallOfFameTitle => 'Tableau d\'honneur';

  @override
  String gridSizeLabel(String size) {
    return '${size}x$size';
  }

  @override
  String gridSizeSemanticsLabel(String size) {
    return 'Grille ${size}x$size';
  }

  @override
  String gridSizeSelectedSemanticsLabel(String size) {
    return 'Grille ${size}x$size, sélectionnée';
  }

  @override
  String get noGamesYet => 'Aucune partie pour l\'instant';

  @override
  String get solveToSeeRecords =>
      'Résolvez un puzzle pour voir vos records ici';

  @override
  String get bestTimeLabel => 'MEILLEUR TEMPS';

  @override
  String get minMovesLabel => 'MOINS DE COUPS';

  @override
  String get noDataPlaceholder => '--';

  @override
  String get recentLogLabel => 'HISTORIQUE RÉCENT';

  @override
  String recentLogTimestamp(
      String day, String month, String hour, String minute) {
    return '$day/$month $hour:$minute';
  }

  @override
  String movesCount(String steps) {
    return '$steps coups';
  }

  @override
  String get photoLoadFailedMessage =>
      'Impossible de charger cette photo enregistrée. Retour au thème Classique.';

  @override
  String get productNameRemoveAds => 'Suppression des pubs';

  @override
  String get productNameGeneric => 'Cet achat';

  @override
  String get storeUnavailableMessage =>
      'L\'App Store est actuellement indisponible. Veuillez réessayer plus tard.';

  @override
  String productUnavailableMessage(String productName) {
    return '$productName n\'est pas disponible pour le moment. Veuillez réessayer plus tard.';
  }

  @override
  String get purchasePendingMessage =>
      'Votre achat est en attente d\'approbation.';

  @override
  String get purchaseCancelledMessage => 'Achat annulé.';

  @override
  String get purchaseFailedMessage => 'Échec de l\'achat. Veuillez réessayer.';

  @override
  String get removeAdsPurchaseSuccessMessage =>
      'Publicités supprimées. Merci pour votre soutien !';

  @override
  String get rewardedAdUnavailableMessage =>
      'Publicité indisponible pour le moment. Veuillez réessayer bientôt.';

  @override
  String get rewardedAdDismissedMessage =>
      'Regardez la publicité jusqu\'au bout pour débloquer les thèmes et le mode photo.';

  @override
  String get themesUnlockedMessage =>
      'Thèmes et mode photo débloqués. Profitez-en !';

  @override
  String alreadyOwnedMessage(String productName) {
    return 'Vous possédez déjà $productName.';
  }

  @override
  String restoreSuccessMessage(String productName) {
    return '$productName restauré.';
  }

  @override
  String get restoreEmptyMessage => 'Aucun achat précédent à restaurer.';

  @override
  String get restoreFailedMessage =>
      'Échec de la restauration. Veuillez réessayer.';

  @override
  String get gameAppBarTitle => 'Classique 15';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get timeLabel => 'TEMPS';

  @override
  String get movesLabel => 'COUPS';

  @override
  String get noRecordYetLabel => 'Aucun record — terminez pour en établir un';

  @override
  String get dailyChallengeTitle => 'Défi du jour';

  @override
  String get dailyChallengeDoneToday => 'Résolu aujourd\'hui ✓';

  @override
  String get dailyChallengeStartButton => 'COMMENCER';

  @override
  String get dailyChallengeReplayButton => 'REJOUER';

  @override
  String dailyChallengeDescription(int size) {
    return 'Tous les joueurs reçoivent la même grille ${size}x$size aujourd\'hui. Commencer remplacera votre partie en cours.';
  }

  @override
  String dailyStreakLabel(int streak, int best) {
    return 'Série : $streak · Record : $best';
  }

  @override
  String personalBestLabel(String time) {
    return 'Record $time';
  }

  @override
  String aheadOfBestLabel(String time) {
    return '$time d\'avance sur le record';
  }

  @override
  String behindBestLabel(String time) {
    return '$time de retard sur le record';
  }

  @override
  String get hintTooltip => 'Indice';

  @override
  String get undoTooltip => 'Annuler';

  @override
  String get outOfHintsTitle => 'Plus d\'indices';

  @override
  String get watchAdButton => 'REGARDER UNE PUB';

  @override
  String outOfHintsMessage(int count) {
    return 'Vous avez utilisé tous vos indices pour ce puzzle. Regardez une courte publicité pour en obtenir $count de plus.';
  }

  @override
  String hintsRefilledMessage(int count) {
    return '$count indices ajoutés.';
  }

  @override
  String get pauseTooltip => 'Pause';

  @override
  String get resumeTooltip => 'Reprendre';

  @override
  String get pausedTapToResumeLabel => 'En pause — touchez pour reprendre';

  @override
  String get newGameTooltip => 'Nouvelle partie';

  @override
  String get settingsSubtitle => 'Personnalisez votre expérience de puzzle';

  @override
  String get gridSizeSectionHeader => 'TAILLE DE LA GRILLE';

  @override
  String get darkModeLabel => 'Mode sombre';

  @override
  String get speedRunModeLabel => 'Mode rapide';

  @override
  String get speedRunModeSubtitle =>
      'Animations plus rapides, déplacement au toucher uniquement';

  @override
  String get speedRunModeInfoTooltip => 'À propos du mode rapide';

  @override
  String get speedRunModeExplanation =>
      'En mode rapide, touchez n\'importe quelle tuile pour la faire glisser vers l\'espace vide — inutile de toucher uniquement les tuiles directement adjacentes. Les animations sont aussi plus rapides, pour résoudre le puzzle le plus vite possible.';

  @override
  String get soundEffectsLabel => 'Effets sonores';

  @override
  String get adsRemovedTitle => 'Publicités supprimées';

  @override
  String get adsRemovedSubtitle => 'Merci de soutenir l\'application !';

  @override
  String get removeAdsTitle => 'Suppression des pubs';

  @override
  String get removeAdsSubtitle =>
      'Supprimez définitivement les publicités de cette application.';

  @override
  String get restorePurchasesTitle => 'Restaurer les achats';

  @override
  String get unavailableLabel => 'Indisponible';

  @override
  String get privacyOptionsTitle => 'Options de confidentialité';

  @override
  String get themesSectionHeader => 'THÈMES';

  @override
  String get unlockThemesTitle => 'Débloquer les thèmes';

  @override
  String get unlockThemesSubtitle =>
      'Thèmes supplémentaires + mode puzzle photo.';

  @override
  String get photoModeTitle => 'Mode photo';

  @override
  String get photoModeSubtitle => 'Transformez une photo en puzzle.';

  @override
  String themeSwatchLabel(String themeName) {
    return 'Thème $themeName';
  }

  @override
  String themeSwatchLockedLabel(String themeName) {
    return 'Thème $themeName, verrouillé';
  }

  @override
  String get themeNameClassic => 'Classique';

  @override
  String get themeNameMidnight => 'Minuit';

  @override
  String get themeNameSunset => 'Coucher de soleil';

  @override
  String get themeNameMint => 'Menthe';

  @override
  String get tutorialStep1Title => 'Glissez pour résoudre';

  @override
  String get tutorialStep1Description =>
      'Touchez une tuile à côté de l\'espace vide pour la faire glisser. Rangez toutes les tuiles dans l\'ordre pour gagner.';

  @override
  String get tutorialStep2Title => 'Bloqué ? Obtenez un indice';

  @override
  String get tutorialStep2Description =>
      'Touchez le bouton d\'indice à tout moment pour voir le meilleur coup suivant.';

  @override
  String get tutorialStep3Title => 'Personnalisez votre expérience';

  @override
  String get tutorialStep3Description =>
      'Ouvrez les réglages pour changer la taille de la grille, les thèmes, le son et plus encore.';

  @override
  String get skipButton => 'PASSER';

  @override
  String get nextButton => 'SUIVANT';

  @override
  String get getStartedButton => 'COMMENCER';

  @override
  String get shareButton => 'PARTAGER';

  @override
  String shareText(String size, String time, String steps) {
    return 'J\'ai résolu le puzzle classique 15 en ${size}x$size en $time avec $steps coups !';
  }

  @override
  String get rankingsButton => 'CLASSEMENT';

  @override
  String get victoryTitle => 'Magnifique !';

  @override
  String victoryDescription(String size) {
    return 'Vous avez terminé le puzzle ${size}x$size en un temps record.';
  }

  @override
  String get advertisementLabel => 'PUBLICITÉ';

  @override
  String get hapticFeedbackLabel => 'Retour haptique';

  @override
  String get hapticFeedbackSubtitle => 'Vibrations tactiles au glissement';

  @override
  String get visualEffectsLabel => 'Effets visuels';

  @override
  String get visualEffectsSubtitle => 'Éclats, micro-vibrations et confettis';

  @override
  String get gameplaySectionHeader => 'JEU ET SENSATIONS';

  @override
  String get accountSectionHeader => 'BOUTIQUE ET CONFIDENTIALITÉ';

  @override
  String progressLockedLabel(int matched, int total) {
    return '$matched/$total placées';
  }

  @override
  String get playAgainButton => 'REJOUER';

  @override
  String get newRecordBadge => 'NOUVEAU RECORD';

  @override
  String get speedTpsLabel => 'VITESSE';

  @override
  String tpsValue(String rate) {
    return '$rate/s';
  }

  @override
  String get gamesSolvedLabel => 'RÉSOLUS';

  @override
  String get avgTimeLabel => 'TEMPS MOYEN';

  @override
  String get dailyBadgeLabel => 'DU JOUR';

  @override
  String get peekPhotoTooltip => 'Maintenir pour voir l\'image';

  @override
  String get showNumbersTooltip => 'Afficher/masquer les numéros';

  @override
  String get switchGridSizeTitle => 'Taille de la grille';

  @override
  String get gridDifficulty3 => 'Rapide · 8 tuiles';

  @override
  String get gridDifficulty4 => 'Classique · 15 tuiles';

  @override
  String get gridDifficulty5 => 'Maître · 24 tuiles';

  @override
  String calloutRowLocked(int number) {
    return 'LIGNE $number COMPLÈTE';
  }

  @override
  String calloutColLocked(int number) {
    return 'COL $number COMPLÈTE';
  }

  @override
  String calloutChain(int count) {
    return 'SÉRIE ×$count';
  }

  @override
  String get calloutFinalStretch => 'DERNIÈRE LIGNE DROITE';

  @override
  String get appearanceLabel => 'Apparence';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get streakCurrentLabel => 'SÉRIE ACTUELLE';

  @override
  String get streakBestLabel => 'MEILLEURE SÉRIE';

  @override
  String streakDaysValue(int days) {
    return '${days}j';
  }

  @override
  String starsEfficiencyLabel(int stars) {
    return '$stars / 3 étoiles';
  }

  @override
  String get playModesSectionHeader => 'MODES DE JEU';

  @override
  String get modeClassicTitle => 'Classique';

  @override
  String get modeClassicSubtitle => 'Le puzzle intemporel à votre rythme';

  @override
  String get modeMoveLimitTitle => 'Coups limités';

  @override
  String get modeMoveLimitSubtitle => 'Résolvez avant d\'épuiser vos coups';

  @override
  String get modeBlitzTitle => 'Blitz chrono';

  @override
  String get modeBlitzSubtitle =>
      'Contre la montre : +5s par ligne ou colonne complète';

  @override
  String get modeMemoryTitle => 'Mémoire';

  @override
  String get modeMemorySubtitle =>
      'Mémorisez le plateau avant que les chiffres ne s\'effacent';

  @override
  String get modeMarathonTitle => 'Marathon';

  @override
  String get modeMarathonSubtitle =>
      'Plateaux croissants en continu sur un chrono partagé';

  @override
  String modeUnlockProgressLabel(int remaining) {
    return 'Résolvez $remaining de plus pour débloquer';
  }

  @override
  String get modeUnlockedBannerTitle => 'NOUVEAU MODE DÉBLOQUÉ';

  @override
  String tryModeButton(String mode) {
    return 'ESSAYER $mode';
  }

  @override
  String get movesLeftLabel => 'COUPS REST.';

  @override
  String get timeLeftLabel => 'TEMPS REST.';

  @override
  String blitzBonusCallout(int seconds) {
    return '+${seconds}s BONUS';
  }

  @override
  String marathonRoundCallout(int round) {
    return 'MANCHE $round';
  }

  @override
  String marathonRoundBadge(int round) {
    return 'M$round';
  }

  @override
  String get memoryMemorizeCallout => 'MÉMORISEZ...';

  @override
  String get memoryPeekButton => 'Aperçu';

  @override
  String get outOfMovesTitle => 'Plus de coups';

  @override
  String outOfMovesDescription(int matched, int total) {
    return 'Vous n\'avez plus de coups avec $matched/$total tuiles placées.';
  }

  @override
  String get timeUpTitle => 'Temps écoulé !';

  @override
  String timeUpDescription(int matched, int total) {
    return 'Le chrono est arrivé à zéro avec $matched/$total tuiles placées.';
  }

  @override
  String get marathonOverTitle => 'Marathon terminé';

  @override
  String marathonOverDescription(int rounds, int steps) {
    return 'Vous avez franchi $rounds manches en $steps coups au total !';
  }

  @override
  String get marathonRoundsClearedLabel => 'MANCHES';

  @override
  String get marathonBestRoundLabel => 'MEILLEUR SCORE';

  @override
  String get tryAgainButton => 'RÉESSAYER';

  @override
  String get backToClassicButton => 'CLASSIQUE';

  @override
  String get recordsTabLabel => 'Records';

  @override
  String get masteryTabLabel => 'Défis';

  @override
  String masteryProgressLabel(int solves) {
    return '$solves puzzles résolus';
  }

  @override
  String get rankApprentice => 'Apprenti';

  @override
  String get rankTactician => 'Tacticien';

  @override
  String get rankSpeedster => 'Rapide';

  @override
  String get rankGrandmaster => 'Grand Maître';

  @override
  String get rankLegend => 'Légende';

  @override
  String get challengeFirstWin => 'Première victoire';

  @override
  String get challengeThreeStar => 'Perfection 3 étoiles';

  @override
  String get challengeNoHint => 'Sans indice (3×)';

  @override
  String get challengeMoveLimit => 'Réussir Coups limités';

  @override
  String get challengeBlitz => 'Réussir Blitz chrono';

  @override
  String get challengeSpeed4x4 => '4×4 en moins de 30s';

  @override
  String get challengeMemory => 'Maîtriser le mode Mémoire';

  @override
  String get challengeMarathon5 => 'Atteindre la manche 5 du Marathon';

  @override
  String get challengeDaily3 => 'Série quotidienne de 3 jours';

  @override
  String get firstMoveGuide =>
      'Touchez une tuile près de la case vide pour glisser';
}
