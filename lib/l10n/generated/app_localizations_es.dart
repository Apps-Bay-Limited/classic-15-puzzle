// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Puzzle Clásico 15';

  @override
  String get close => 'CERRAR';

  @override
  String tileLabel(String number) {
    return 'Ficha $number';
  }

  @override
  String get emptyTileLabel => 'Espacio vacío';

  @override
  String get hallOfFameTitle => 'Salón de la fama';

  @override
  String gridSizeLabel(String size) {
    return '${size}x$size';
  }

  @override
  String gridSizeSemanticsLabel(String size) {
    return 'Cuadrícula ${size}x$size';
  }

  @override
  String gridSizeSelectedSemanticsLabel(String size) {
    return 'Cuadrícula ${size}x$size, seleccionada';
  }

  @override
  String get noGamesYet => 'Aún no hay partidas';

  @override
  String get solveToSeeRecords =>
      'Resuelve un rompecabezas para ver tus récords aquí';

  @override
  String get bestTimeLabel => 'MEJOR TIEMPO';

  @override
  String get minMovesLabel => 'MENOS MOVIMIENTOS';

  @override
  String get noDataPlaceholder => '--';

  @override
  String get recentLogLabel => 'REGISTRO RECIENTE';

  @override
  String recentLogTimestamp(
      String day, String month, String hour, String minute) {
    return '$day/$month $hour:$minute';
  }

  @override
  String movesCount(String steps) {
    return '$steps movimientos';
  }

  @override
  String get photoLoadFailedMessage =>
      'No se pudo cargar esa foto guardada. Se volvió al tema Clásico.';

  @override
  String get productNameRemoveAds => 'Eliminar anuncios';

  @override
  String get productNameGeneric => 'Esa compra';

  @override
  String get storeUnavailableMessage =>
      'La App Store no está disponible en este momento. Inténtalo de nuevo más tarde.';

  @override
  String productUnavailableMessage(String productName) {
    return '$productName no está disponible en este momento. Inténtalo de nuevo más tarde.';
  }

  @override
  String get purchasePendingMessage =>
      'Tu compra está pendiente de aprobación.';

  @override
  String get purchaseCancelledMessage => 'Compra cancelada.';

  @override
  String get purchaseFailedMessage => 'La compra falló. Inténtalo de nuevo.';

  @override
  String get removeAdsPurchaseSuccessMessage =>
      '¡Anuncios eliminados. Gracias por tu apoyo!';

  @override
  String get rewardedAdUnavailableMessage =>
      'El anuncio no está disponible en este momento. Inténtalo de nuevo pronto.';

  @override
  String get rewardedAdDismissedMessage =>
      'Mira el anuncio completo para desbloquear los temas y el modo foto.';

  @override
  String get themesUnlockedMessage =>
      '¡Temas y modo foto desbloqueados! Disfrútalos.';

  @override
  String alreadyOwnedMessage(String productName) {
    return 'Ya tienes $productName.';
  }

  @override
  String restoreSuccessMessage(String productName) {
    return '$productName restaurado.';
  }

  @override
  String get restoreEmptyMessage =>
      'No se encontró ninguna compra anterior para restaurar.';

  @override
  String get restoreFailedMessage =>
      'La restauración falló. Inténtalo de nuevo.';

  @override
  String get gameAppBarTitle => 'Clásico 15';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get timeLabel => 'TIEMPO';

  @override
  String get movesLabel => 'MOVIMIENTOS';

  @override
  String get noRecordYetLabel => 'Sin récord — termina para establecer uno';

  @override
  String get dailyChallengeTitle => 'Reto diario';

  @override
  String get dailyChallengeDoneToday => 'Resuelto hoy ✓';

  @override
  String get dailyChallengeStartButton => 'EMPEZAR';

  @override
  String get dailyChallengeReplayButton => 'JUGAR DE NUEVO';

  @override
  String dailyChallengeDescription(int size) {
    return 'Hoy todos los jugadores reciben el mismo tablero de ${size}x$size. Empezarlo reemplazará tu partida actual.';
  }

  @override
  String dailyStreakLabel(int streak, int best) {
    return 'Racha: $streak · Mejor: $best';
  }

  @override
  String personalBestLabel(String time) {
    return 'Récord $time';
  }

  @override
  String aheadOfBestLabel(String time) {
    return '$time por delante del récord';
  }

  @override
  String behindBestLabel(String time) {
    return '$time por detrás del récord';
  }

  @override
  String get hintTooltip => 'Pista';

  @override
  String get undoTooltip => 'Deshacer';

  @override
  String get outOfHintsTitle => 'Sin pistas';

  @override
  String get watchAdButton => 'VER ANUNCIO';

  @override
  String outOfHintsMessage(int count) {
    return 'Has usado todas tus pistas para este rompecabezas. Mira un anuncio corto para conseguir $count más.';
  }

  @override
  String hintsRefilledMessage(int count) {
    return '$count pistas añadidas.';
  }

  @override
  String get pauseTooltip => 'Pausa';

  @override
  String get resumeTooltip => 'Reanudar';

  @override
  String get pausedTapToResumeLabel => 'En pausa: toca para reanudar';

  @override
  String get newGameTooltip => 'Nueva partida';

  @override
  String get settingsSubtitle => 'Personaliza tu experiencia de rompecabezas';

  @override
  String get gridSizeSectionHeader => 'TAMAÑO DE CUADRÍCULA';

  @override
  String get darkModeLabel => 'Modo oscuro';

  @override
  String get speedRunModeLabel => 'Modo velocidad';

  @override
  String get speedRunModeSubtitle =>
      'Animaciones más rápidas, movimiento solo con toques';

  @override
  String get speedRunModeInfoTooltip => 'Acerca del modo velocidad';

  @override
  String get speedRunModeExplanation =>
      'En el modo velocidad, toca cualquier ficha para deslizarla hacia el espacio vacío; no es necesario tocar solo las fichas directamente adyacentes. Las animaciones también son más rápidas, para que resuelvas el rompecabezas lo más rápido posible.';

  @override
  String get soundEffectsLabel => 'Efectos de sonido';

  @override
  String get adsRemovedTitle => 'Anuncios eliminados';

  @override
  String get adsRemovedSubtitle => '¡Gracias por apoyar la aplicación!';

  @override
  String get removeAdsTitle => 'Eliminar anuncios';

  @override
  String get removeAdsSubtitle =>
      'Elimina los anuncios de esta aplicación de forma permanente.';

  @override
  String get restorePurchasesTitle => 'Restaurar compras';

  @override
  String get unavailableLabel => 'No disponible';

  @override
  String get privacyOptionsTitle => 'Opciones de privacidad';

  @override
  String get themesSectionHeader => 'TEMAS';

  @override
  String get unlockThemesTitle => 'Desbloquear temas';

  @override
  String get unlockThemesSubtitle =>
      'Paletas adicionales + modo de rompecabezas con foto.';

  @override
  String get photoModeTitle => 'Modo foto';

  @override
  String get photoModeSubtitle => 'Convierte una foto en tu rompecabezas.';

  @override
  String themeSwatchLabel(String themeName) {
    return 'Tema $themeName';
  }

  @override
  String themeSwatchLockedLabel(String themeName) {
    return 'Tema $themeName, bloqueado';
  }

  @override
  String get themeNameClassic => 'Clásico';

  @override
  String get themeNameMidnight => 'Medianoche';

  @override
  String get themeNameSunset => 'Atardecer';

  @override
  String get themeNameMint => 'Menta';

  @override
  String get tutorialStep1Title => 'Desliza para resolver';

  @override
  String get tutorialStep1Description =>
      'Toca una ficha junto al espacio vacío para deslizarla a su lugar. Ordena todas las fichas para ganar.';

  @override
  String get tutorialStep2Title => '¿Atascado? Obtén una pista';

  @override
  String get tutorialStep2Description =>
      'Toca el botón de pista en cualquier momento para ver el mejor movimiento siguiente.';

  @override
  String get tutorialStep3Title => 'Hazlo a tu manera';

  @override
  String get tutorialStep3Description =>
      'Abre Ajustes para cambiar el tamaño de la cuadrícula, los temas, el sonido y más.';

  @override
  String get skipButton => 'OMITIR';

  @override
  String get nextButton => 'SIGUIENTE';

  @override
  String get getStartedButton => 'EMPEZAR';

  @override
  String get shareButton => 'COMPARTIR';

  @override
  String shareText(String size, String time, String steps) {
    return '¡Resolví el Puzzle Clásico 15 en ${size}x$size en $time con $steps movimientos!';
  }

  @override
  String get rankingsButton => 'CLASIFICACIÓN';

  @override
  String get victoryTitle => '¡Magnífico!';

  @override
  String victoryDescription(String size) {
    return 'Completaste el rompecabezas ${size}x$size en un tiempo récord.';
  }

  @override
  String get advertisementLabel => 'PUBLICIDAD';

  @override
  String get hapticFeedbackLabel => 'Vibración háptica';

  @override
  String get hapticFeedbackSubtitle => 'Toques táctiles al deslizar y encajar';

  @override
  String get visualEffectsLabel => 'Efectos visuales';

  @override
  String get visualEffectsSubtitle => 'Chispas, impacto y confeti de victoria';

  @override
  String get gameplaySectionHeader => 'JUEGO Y SENSACIONES';

  @override
  String get accountSectionHeader => 'TIENDA Y PRIVACIDAD';

  @override
  String progressLockedLabel(int matched, int total) {
    return '$matched/$total en su sitio';
  }

  @override
  String get playAgainButton => 'JUGAR DE NUEVO';

  @override
  String get newRecordBadge => 'NUEVO RÉCORD';

  @override
  String get speedTpsLabel => 'VELOCIDAD';

  @override
  String tpsValue(String rate) {
    return '$rate/s';
  }

  @override
  String get gamesSolvedLabel => 'RESUELTOS';

  @override
  String get avgTimeLabel => 'TIEMPO MEDIO';

  @override
  String get dailyBadgeLabel => 'DIARIO';

  @override
  String get peekPhotoTooltip => 'Mantén para ver la foto';

  @override
  String get showNumbersTooltip => 'Mostrar/ocultar números';

  @override
  String get switchGridSizeTitle => 'Tamaño del tablero';

  @override
  String get gridDifficulty3 => 'Rápido · 8 fichas';

  @override
  String get gridDifficulty4 => 'Clásico · 15 fichas';

  @override
  String get gridDifficulty5 => 'Maestro · 24 fichas';

  @override
  String calloutRowLocked(int number) {
    return 'FILA $number COMPLETA';
  }

  @override
  String calloutColLocked(int number) {
    return 'COL $number COMPLETA';
  }

  @override
  String calloutChain(int count) {
    return 'RACHA ×$count';
  }

  @override
  String get calloutFinalStretch => 'RECTA FINAL';

  @override
  String get appearanceLabel => 'Apariencia';

  @override
  String get themeModeSystem => 'Sistema';

  @override
  String get themeModeLight => 'Claro';

  @override
  String get themeModeDark => 'Oscuro';

  @override
  String get streakCurrentLabel => 'RACHA ACTUAL';

  @override
  String get streakBestLabel => 'MEJOR RACHA';

  @override
  String streakDaysValue(int days) {
    return '${days}d';
  }

  @override
  String starsEfficiencyLabel(int stars) {
    return '$stars / 3 estrellas';
  }

  @override
  String get playModesSectionHeader => 'MODOS DE JUEGO';

  @override
  String get modeClassicTitle => 'Clásico';

  @override
  String get modeClassicSubtitle => 'Rompecabezas clásico a tu propio ritmo';

  @override
  String get modeMoveLimitTitle => 'Límite de movimientos';

  @override
  String get modeMoveLimitSubtitle =>
      'Resuelve antes de quedarte sin movimientos';

  @override
  String get modeBlitzTitle => 'Contrarreloj';

  @override
  String get modeBlitzSubtitle =>
      'Vence al reloj: completa una fila o columna para +5s';

  @override
  String get modeMemoryTitle => 'Memoria';

  @override
  String get modeMemorySubtitle =>
      'Memoriza el tablero antes de que desaparezcan los números';

  @override
  String get modeMarathonTitle => 'Maratón';

  @override
  String get modeMarathonSubtitle =>
      'Tableros crecientes sin pausa con reloj compartido';

  @override
  String modeUnlockProgressLabel(int remaining) {
    return 'Resuelve $remaining más para desbloquear';
  }

  @override
  String get modeUnlockedBannerTitle => '¡NUEVO MODO DESBLOQUEADO!';

  @override
  String tryModeButton(String mode) {
    return 'PROBAR $mode';
  }

  @override
  String get movesLeftLabel => 'RESTANTES';

  @override
  String get timeLeftLabel => 'TIEMPO REST.';

  @override
  String blitzBonusCallout(int seconds) {
    return '+${seconds}s BONUS';
  }

  @override
  String marathonRoundCallout(int round) {
    return 'RONDA $round';
  }

  @override
  String marathonRoundBadge(int round) {
    return 'R$round';
  }

  @override
  String get memoryMemorizeCallout => 'MEMORIZA...';

  @override
  String get memoryPeekButton => 'Ver';

  @override
  String get outOfMovesTitle => 'Sin movimientos';

  @override
  String outOfMovesDescription(int matched, int total) {
    return 'Te quedaste sin movimientos con $matched/$total fichas en su sitio.';
  }

  @override
  String get timeUpTitle => '¡Se acabó el tiempo!';

  @override
  String timeUpDescription(int matched, int total) {
    return 'El reloj llegó a cero con $matched/$total fichas en su sitio.';
  }

  @override
  String get marathonOverTitle => 'Maratón completado';

  @override
  String marathonOverDescription(int rounds, int steps) {
    return '¡Superaste $rounds rondas en $steps movimientos totales!';
  }

  @override
  String get marathonRoundsClearedLabel => 'RONDAS';

  @override
  String get marathonBestRoundLabel => 'MEJOR MARCA';

  @override
  String get tryAgainButton => 'REINTENTAR';

  @override
  String get backToClassicButton => 'CLÁSICO';

  @override
  String get recordsTabLabel => 'Récords';

  @override
  String get masteryTabLabel => 'Desafíos';

  @override
  String masteryProgressLabel(int solves) {
    return '$solves partidas resueltas';
  }

  @override
  String get rankApprentice => 'Aprendiz';

  @override
  String get rankTactician => 'Estratega';

  @override
  String get rankSpeedster => 'Veloz';

  @override
  String get rankGrandmaster => 'Gran Maestro';

  @override
  String get rankLegend => 'Leyenda';

  @override
  String get challengeFirstWin => 'Primera victoria';

  @override
  String get challengeThreeStar => 'Perfección de 3 estrellas';

  @override
  String get challengeNoHint => 'Sin pistas (3×)';

  @override
  String get challengeMoveLimit => 'Supera Límite de movimientos';

  @override
  String get challengeBlitz => 'Supera Contrarreloj';

  @override
  String get challengeSpeed4x4 => '4×4 en menos de 30s';

  @override
  String get challengeMemory => 'Domina el modo Memoria';

  @override
  String get challengeMarathon5 => 'Llega a la ronda 5 de Maratón';

  @override
  String get challengeDaily3 => 'Racha diaria de 3 días';

  @override
  String get firstMoveGuide =>
      'Toca una ficha junto al espacio vacío para deslizar';
}
