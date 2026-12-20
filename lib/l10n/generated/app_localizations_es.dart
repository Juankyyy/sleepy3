// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get cancel => 'Cancelar';

  @override
  String get apply => 'Aplicar';

  @override
  String get close => 'Cerrar';

  @override
  String get retry => 'Reintentar';

  @override
  String get recapMonthlyTitle => 'Recap mensual';

  @override
  String get recapButtonLabel => 'Recap';

  @override
  String get recapNewAction => 'Ver el nuevo recap mensual';

  @override
  String get recapReplayAction => 'Volver a ver el recap mensual';

  @override
  String recapSource(String source) {
    return 'Fuente: $source';
  }

  @override
  String get recapPartialTitle => 'Recap parcial';

  @override
  String get recapComparisonLimited =>
      'El historial disponible no cubre todo el mes anterior.';

  @override
  String recapStep(int current, int total) {
    return '$current de $total';
  }

  @override
  String recapSpokenStep(String step, String title) {
    return 'Historia $step: $title';
  }

  @override
  String get recapPrevious => 'Anterior';

  @override
  String get recapNext => 'Siguiente';

  @override
  String get recapDone => 'Listo';

  @override
  String get recapEmptyTitle => 'No hay noches disponibles';

  @override
  String get recapEmptySupport => 'No hay noches registradas en este periodo.';

  @override
  String get recapEmptyPartial =>
      'No hay noches registradas en la parte del periodo que Sleepy3 puede leer.';

  @override
  String get recapSummaryTitle => 'Tu sueño en horas';

  @override
  String recapCoverage(int recorded, int total) {
    return '$recorded de $total noches registradas';
  }

  @override
  String recapNightlyAverage(String duration) {
    return '$duration de media por noche registrada';
  }

  @override
  String get recapGoalTitle => 'Noches en las que alcanzaste tu meta';

  @override
  String recapGoalCount(int met, int recorded) {
    return '$met de $recorded';
  }

  @override
  String recapGoalSupport(String duration) {
    return 'Tu meta actual es dormir $duration por noche.';
  }

  @override
  String recapStreak(int nights) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: 'Mejor racha: $nights noches seguidas',
      one: 'Mejor racha: 1 noche',
    );
    return '$_temp0';
  }

  @override
  String get recapRhythmTitle => 'Tu ritmo de sueño';

  @override
  String recapBedtimeValue(String time) {
    return 'Hora media de dormir: $time';
  }

  @override
  String recapWakeValue(String time) {
    return 'Hora media de despertar: $time';
  }

  @override
  String get recapComparisonTitle => 'Comparado con el mes anterior';

  @override
  String recapLess(String duration) {
    return '$duration menos';
  }

  @override
  String recapMore(String duration) {
    return '$duration más';
  }

  @override
  String get recapLessPerNight => 'Menos sueño por noche registrada, de media.';

  @override
  String get recapMorePerNight => 'Más sueño por noche registrada, de media.';

  @override
  String get recapSame => 'Casi la misma duración por noche registrada.';

  @override
  String get recapLongestTitle => 'Tu noche más larga';

  @override
  String get delete => 'Eliminar';

  @override
  String get save => 'Guardar';

  @override
  String get allow => 'Permitir';

  @override
  String get notNow => 'Ahora no';

  @override
  String get navHome => 'Inicio';

  @override
  String get navStats => 'Estadísticas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get mainNavigation => 'Navegación principal';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get appearance => 'Apariencia';

  @override
  String get reminders => 'Recordatorios';

  @override
  String get sleepReminder => 'Aviso de sueño';

  @override
  String get sleepReminderOff => 'Desactivado';

  @override
  String get sleepReminderDaily => 'Todos los días';

  @override
  String sleepReminderEveryDay(String time) {
    return 'Todos los días a las $time';
  }

  @override
  String get reminderTime => 'Hora del recordatorio';

  @override
  String get notificationsOff => 'Las notificaciones están desactivadas';

  @override
  String get notificationsOffSupport =>
      'Permite que Sleepy3 envíe la notificación.';

  @override
  String get notificationsPermissionNeeded =>
      'Permite las notificaciones para recibir el recordatorio de sueño.';

  @override
  String get sleepReminderScheduleFailed =>
      'No se pudo programar el recordatorio. Inténtalo de nuevo.';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get sleepReminderNotificationTitle => 'Hora de registrar tu sueño';

  @override
  String get sleepReminderNotificationBody =>
      'Toca Iniciar sueño cuando apagues la luz.';

  @override
  String get sleepReminderStartAction => 'Iniciar sueño';

  @override
  String get sleepReminderChannelName => 'Recordatorio de sueño';

  @override
  String get sleepReminderChannelDescription =>
      'Un recordatorio nocturno para registrar tu sueño.';

  @override
  String get sleepingNotificationTitle => 'Durmiendo';

  @override
  String get pendingSleepNotificationTitle => 'La sesión empieza en';

  @override
  String pendingSleepNotificationBody(String time) {
    return 'Inicio previsto: $time';
  }

  @override
  String sleepingNotificationBody(String goal, String time) {
    return 'Objetivo $goal · hasta las $time';
  }

  @override
  String get sleepingNotificationChannelName => 'Estado del sueño';

  @override
  String get sleepingNotificationChannelDescription =>
      'Un temporizador discreto mientras duermes.';

  @override
  String get sleepingNotificationOngoing => 'En curso';

  @override
  String get sleepStatusNotification => 'Sueño en curso';

  @override
  String get sleepStatusNotificationSupport =>
      'Muestra un temporizador en vivo mientras duermes.';

  @override
  String get sleepStatusNotificationOff => 'Desactivado';

  @override
  String get sleepStatusNotificationPermissionNeeded =>
      'Permite las notificaciones para mostrar el estado del sueño.';

  @override
  String get sleepData => 'Datos de sueño';

  @override
  String get data => 'Datos';

  @override
  String get exportHistory => 'Exportar historial';

  @override
  String get exportHistorySupport =>
      'Guarda el historial que ves en Estadísticas en un archivo.';

  @override
  String get importHistory => 'Importar historial';

  @override
  String get importHistorySupport =>
      'Restaura el historial de sueño desde un archivo de Sleepy3.';

  @override
  String get googleHealth => 'Google Health';

  @override
  String get about => 'Acerca de';

  @override
  String get theme => 'Tema';

  @override
  String get timeFormat => 'Formato de hora';

  @override
  String get language => 'Idioma';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeAmoled => 'AMOLED';

  @override
  String get timeFormat12 => '12 horas';

  @override
  String get timeFormat24 => '24 horas';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get privacy => 'Privacidad';

  @override
  String get version => 'Versión';

  @override
  String versionValue(String version) {
    return 'Versión $version';
  }

  @override
  String get licenses => 'Licencias';

  @override
  String get openRepository => 'Abrir repositorio';

  @override
  String get aboutUpdatesNote =>
      'Las actualizaciones son manuales: descarga el APK desde GitHub e instálalo sobre esta versión. Tus datos se conservan.';

  @override
  String get updateCheckTitle => 'Buscar actualizaciones';

  @override
  String get updateCheckSupport =>
      'Comprueba si hay una versión más reciente en GitHub.';

  @override
  String get updateChecking => 'Comprobando actualizaciones…';

  @override
  String get updateCheckingShort => 'Comprobando…';

  @override
  String updateUpToDate(String version) {
    return 'Sleepy3 $version es la última versión.';
  }

  @override
  String updateAvailableDownload(String version) {
    return 'La versión $version está disponible. Toca para descargar el APK.';
  }

  @override
  String get updateCheckFailed =>
      'No se pudieron buscar actualizaciones. Toca para reintentar.';

  @override
  String get updateOpenFailed =>
      'No se pudo abrir el enlace. Inténtalo de nuevo.';

  @override
  String get updateDialogTitle => 'Nueva versión disponible';

  @override
  String updateDialogSemantic(String version) {
    return 'Nueva versión disponible: Sleepy3 $version';
  }

  @override
  String updateDialogSemanticRange(String current, String latest) {
    return 'Nueva versión disponible: Sleepy3 $current a $latest';
  }

  @override
  String get updateWhatsNew => 'Novedades';

  @override
  String get updateSummaryFallback =>
      'Consulta las novedades completas en GitHub.';

  @override
  String get updateOpenGitHub => 'Ver en GitHub';

  @override
  String get updateDownload => 'Descargar';

  @override
  String get updateDontRemind => 'No recordar otra vez';

  @override
  String get updateCloseTooltip => 'Cerrar; te lo recordaré en 24 horas';

  @override
  String get privacyLocal => 'Solo en este dispositivo.';

  @override
  String get privacyHealth =>
      'Guardado en Health Connect. Google Health puede leerlo.';

  @override
  String get source => 'Fuente';

  @override
  String get sleepStartDelay => 'Tiempo para dormirse';

  @override
  String get noSleepStartDelay => 'Sin espera';

  @override
  String get sleepStartDelaySaveFailed =>
      'No se pudo guardar el tiempo para dormirse.';

  @override
  String sleepStartsIn(String countdown) {
    return 'El registro empieza en $countdown';
  }

  @override
  String get untilSleepStart => 'Para que empiece la sesión';

  @override
  String get slideToCancelSleepStart => 'Desliza para cancelar';

  @override
  String get slideToCancelSleepStartHint =>
      'Desliza el círculo a la derecha o toca dos veces para cancelar.';

  @override
  String get sleepStartFailed =>
      'No se pudo programar la sesión. Inténtalo de nuevo.';

  @override
  String get cancelSleepStartFailed =>
      'No se pudo cancelar el inicio de la sesión. Inténtalo de nuevo.';

  @override
  String get import => 'Importar';

  @override
  String get importSupport => 'Descarga de Google Health a la copia local.';

  @override
  String get sleepDataSourceDialogTitle => 'Fuente de datos de sueño';

  @override
  String get sourceLocal => 'Local';

  @override
  String get sourceHealth => 'Google Health';

  @override
  String get status => 'Estado';

  @override
  String get connected => 'Conectado';

  @override
  String connectedPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Conectado · $count pendientes',
      one: 'Conectado · 1 pendiente',
    );
    return '$_temp0';
  }

  @override
  String connectedLastSync(String time) {
    return 'Conectado · Última sincronización $time';
  }

  @override
  String get permissionNeeded => 'Permiso necesario';

  @override
  String get notAvailable => 'No disponible';

  @override
  String get updateRequired => 'Actualización necesaria';

  @override
  String get checking => 'Comprobando…';

  @override
  String get connect => 'Conectar';

  @override
  String get connectSupport =>
      'Permite que Sleepy3 lea y escriba datos de sueño.';

  @override
  String get install => 'Instalar';

  @override
  String get installSupport => 'Obtén o actualiza Health Connect.';

  @override
  String get sendLocalHistory => 'Enviar historial local';

  @override
  String get sendLocalHistorySupport =>
      'Copia las sesiones pendientes a Google Health.';

  @override
  String get healthPermissionReadWrite =>
      'Google Health necesita permiso para leer y escribir datos de sueño.';

  @override
  String get sleepAction => 'Dormir';

  @override
  String get wakeAction => 'Despertar';

  @override
  String get slideToWake => 'Desliza para despertar';

  @override
  String get slideToWakeHint =>
      'Desliza el círculo hacia la derecha o haz doble toque para confirmar.';

  @override
  String get wakeSlideJustNow => 'Ahora';

  @override
  String get wakeSlideJustNowSemantics =>
      'Acabas de dormirte. Desliza para despertar.';

  @override
  String wakeSlideSemantics(String duration) {
    return 'Llevas $duration durmiendo. Desliza para despertar.';
  }

  @override
  String get savingSession => 'Guardando sesión';

  @override
  String get sessionSaved => 'Sesión guardada';

  @override
  String get sessionDiscarded => 'Sesión descartada';

  @override
  String get sessionSaveFailed => 'No se pudo guardar la sesión';

  @override
  String get dayStatus => 'Día · listo para despertar';

  @override
  String get nightStatus => 'Noche · hora de descansar';

  @override
  String get dayStatusSpoken => 'Día, listo para despertar';

  @override
  String get nightStatusSpoken => 'Noche, hora de descansar';

  @override
  String currentTime(String time) {
    return 'Hora actual $time';
  }

  @override
  String sleepingSince(String time) {
    return 'Durmiendo desde las $time';
  }

  @override
  String lastSession(String duration) {
    return 'Última sesión: $duration';
  }

  @override
  String get noActiveSession => 'No hay sesión activa';

  @override
  String get tapSleepAtNight => 'Toca Dormir cuando apagues la luz';

  @override
  String get sleepTooShortTitle => 'Sueño demasiado corto';

  @override
  String get sleepTooShortBody =>
      'Las sesiones de menos de 10 minutos no se registran. ¿Seguro que quieres descartar esta sesión?';

  @override
  String get keepSleeping => 'Seguir durmiendo';

  @override
  String get discardSession => 'Descartar sesión';

  @override
  String get sleepTooLongTitle => 'Sueño demasiado largo';

  @override
  String get sleepTooLongBody =>
      'Las sesiones de más de 24 horas no se registran. Edita la hora de inicio para conservar esta sesión o descártala.';

  @override
  String get editStartTime => 'Editar hora de inicio';

  @override
  String get startTimeNotSaved => 'No se guardó la hora de inicio';

  @override
  String get selectSleepDate => 'Selecciona la fecha de dormir';

  @override
  String get selectSleepTime => 'Selecciona la hora de dormir';

  @override
  String get selectWakeDate => 'Selecciona la fecha de despertar';

  @override
  String get selectWakeTime => 'Selecciona la hora de despertar';

  @override
  String get last3Days => 'Últimos 3 días';

  @override
  String last3DaysAverage(String average) {
    return 'Últimos 3 días · $average de media';
  }

  @override
  String get last3DaysNoAverage => 'Últimos 3 días · sin media';

  @override
  String get today => 'Hoy';

  @override
  String get yesterday => 'Ayer';

  @override
  String daysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $count días',
      one: 'Hace 1 día',
    );
    return '$_temp0';
  }

  @override
  String get noAverageSpoken => ', sin media';

  @override
  String averageSpoken(String duration) {
    return ', media $duration';
  }

  @override
  String get noSessionSpoken => 'sin sesión';

  @override
  String get loadingSleepHistorySemantic => 'Cargando el historial de sueño';

  @override
  String get loadingSleepHistory => 'Cargando el historial de sueño…';

  @override
  String get historyLoadError => 'No se pudo cargar el historial de sueño';

  @override
  String get historyLoadErrorSupport =>
      'Tus sesiones están a salvo. Inténtalo de nuevo.';

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get statsSupport => 'Tu sueño, noche a noche.';

  @override
  String statsSupportingSleeping(String time) {
    return 'Durmiendo desde las $time · aparecerá cuando despiertes.';
  }

  @override
  String get advancedStatsTitle => 'Estadísticas avanzadas';

  @override
  String get advancedStatsAction => 'Ver estadísticas avanzadas';

  @override
  String get statsSummary => 'Resumen de estadísticas';

  @override
  String get statsSummarySupport =>
      'Elige el bloque que aparece sobre Ver estadísticas avanzadas. Solo uno a la vez.';

  @override
  String statsSummaryCurrentBlock(String block) {
    return 'Bloque actual: $block';
  }

  @override
  String get statsSummaryKeyMetrics => 'Métricas clave';

  @override
  String get statsSummaryKeyData => 'Datos clave';

  @override
  String get history => 'Historial';

  @override
  String get timeRange => 'Rango de tiempo';

  @override
  String get rangeWeek => 'Semana';

  @override
  String get rangeMonth => 'Mes';

  @override
  String get rangeThreeMonths => '3 meses';

  @override
  String get rangeYear => 'Año';

  @override
  String get rangeAll => 'Todo';

  @override
  String get averageSleep => 'Sueño medio';

  @override
  String get noNightsInRange => 'No hay noches en este rango';

  @override
  String summarySupporting(int nights, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights noches',
      one: '1 noche',
    );
    return 'Durante $_temp0 · $total en total';
  }

  @override
  String get showAll => 'Mostrar todo';

  @override
  String summarySpoken(String average, int nights, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights noches',
      one: '1 noche',
    );
    return 'Sueño medio $average, durante $_temp0, $total en total';
  }

  @override
  String get summarySpokenNoNights =>
      'Sueño medio, no hay noches en este rango';

  @override
  String heroCoverageWindow(int recorded, int window) {
    String _temp0 = intl.Intl.pluralLogic(
      window,
      locale: localeName,
      other: '$window noches',
      one: '1 noche',
    );
    return '$recorded de $_temp0';
  }

  @override
  String heroCoverageAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noches registradas',
      one: '1 noche registrada',
    );
    return '$_temp0';
  }

  @override
  String heroComparison(String previous, String delta) {
    return 'frente a $previous: $delta';
  }

  @override
  String get previousRangeWeek => 'semana anterior';

  @override
  String get previousRangeMonth => 'mes anterior';

  @override
  String get previousRangeThreeMonths => '3 meses anteriores';

  @override
  String get previousRangeYear => 'año anterior';

  @override
  String get metricGoalHitRate => 'Objetivo cumplido';

  @override
  String metricGoalHitSupport(int met, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total noches',
      one: '1 noche',
    );
    return '$met de $_temp0';
  }

  @override
  String metricPercent(int percent) {
    return '$percent %';
  }

  @override
  String get metricScheduleConsistency => 'Consistencia del horario';

  @override
  String get metricBedtime => 'al acostarse';

  @override
  String metricVariability(String duration) {
    return '±$duration';
  }

  @override
  String get metricSleepBalance => 'Balance de sueño';

  @override
  String metricBalanceSurplus(String goal) {
    return 'superávit · frente al objetivo de $goal';
  }

  @override
  String metricBalanceDebt(String goal) {
    return 'deuda · frente al objetivo de $goal';
  }

  @override
  String metricBalanceEven(String goal) {
    return 'equilibrio · frente al objetivo de $goal';
  }

  @override
  String get metricBestStreak => 'Mejor racha';

  @override
  String metricBestStreakSupport(int count) {
    return 'actual $count';
  }

  @override
  String metricNights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noches',
      one: '1 noche',
    );
    return '$_temp0';
  }

  @override
  String get metricNeedsTwoNights => 'Necesita 2 noches';

  @override
  String durationSignedPositive(String duration) {
    return '+$duration';
  }

  @override
  String durationSignedNegative(String duration) {
    return '−$duration';
  }

  @override
  String get chartSleepDurationTitle => 'Duración del sueño';

  @override
  String chartSleepDurationSupport(String range, int nights, String goal) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights noches registradas',
      one: '1 noche registrada',
    );
    return '$range · $_temp0 · Objetivo $goal';
  }

  @override
  String chartTooltipDate(String date, String duration) {
    return '$date · $duration';
  }

  @override
  String chartTooltipSessions(String date, String duration, int sessions) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sesiones',
      one: '1 sesión',
    );
    return '$date · $duration · $_temp0';
  }

  @override
  String chartTooltipAverageValue(String duration) {
    return '$duration de media';
  }

  @override
  String chartTooltipNights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count noches',
      one: '1 noche',
    );
    return '$_temp0';
  }

  @override
  String chartTooltipNoData(String range) {
    return '$range · Sin noche registrada';
  }

  @override
  String chartDurationSpoken(
    String range,
    String average,
    String best,
    String worst,
    int short,
    int missing,
    String goal,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      short,
      locale: localeName,
      other: '$short noches por debajo del objetivo de $goal',
      one: '1 noche por debajo del objetivo de $goal',
      zero: 'Ninguna noche por debajo del objetivo de $goal',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing noches sin datos',
      one: '1 noche sin datos',
      zero: 'Ninguna noche sin datos',
    );
    return 'Duración del sueño en $range. Media $average. Mejor noche $best. Noche más corta $worst. $_temp0. $_temp1.';
  }

  @override
  String get chartSleepWindowTitle => 'Ventana de sueño';

  @override
  String chartSleepWindowSupport(String range) {
    return 'De acostarse a despertar · $range';
  }

  @override
  String chartWindowSpoken(
    String range,
    String bedtime,
    String wake,
    int missing,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing noches no tienen datos',
      one: '1 noche no tiene datos',
      zero: 'Todas las noches tienen datos',
    );
    return 'Ventana de sueño en $range. Hora media de acostarse $bedtime y de despertar $wake. $_temp0.';
  }

  @override
  String get chartWeekdayTitle => 'Por día de la semana';

  @override
  String chartWeekdaySupport(String range) {
    return 'Media según el día de despertar · $range';
  }

  @override
  String get chartWeekdayBest => 'Mejor';

  @override
  String chartWeekdaySpoken(
    String range,
    String best,
    String average,
    int count,
  ) {
    return 'Sueño medio por día de la semana en $range. $best es la media más larga con $average. $count de 7 días tienen datos.';
  }

  @override
  String get insightsTitle => 'Datos clave';

  @override
  String get insightBestNight => 'Mejor noche';

  @override
  String get insightShortestNight => 'Noche más corta';

  @override
  String get insightAverageBedtime => 'Hora media de acostarse';

  @override
  String get insightAverageWake => 'Hora media de despertar';

  @override
  String get insightBedtimeVariability => 'Variación al acostarse';

  @override
  String get insightDistribution => 'Distribución';

  @override
  String insightDistributionSpoken(
    int underSix,
    int sixToSeven,
    int sevenToEight,
    int eightToNine,
    int ninePlus,
  ) {
    return 'Distribución de la duración del sueño. $underSix noches de menos de 6 horas, $sixToSeven de 6 a 7 horas, $sevenToEight de 7 a 8 horas, $eightToNine de 8 a 9 horas y $ninePlus de 9 horas o más.';
  }

  @override
  String get sleepBandUnderSix => 'Menos de 6 h';

  @override
  String get sleepBandSixToSeven => '6–7 h';

  @override
  String get sleepBandSevenToEight => '7–8 h';

  @override
  String get sleepBandEightToNine => '8–9 h';

  @override
  String get sleepBandNinePlus => '9 h+';

  @override
  String get noSleepHistoryHealth =>
      'No hay historial de sueño en Google Health';

  @override
  String get noSleepHistory => 'Aún no hay historial de sueño';

  @override
  String get noSleepHistoryHealthSupport =>
      'Las sesiones de sueño de Health Connect aparecerán aquí.';

  @override
  String get noSleepHistorySleepingSupport =>
      'Tu primera noche aparecerá aquí cuando te despiertes.';

  @override
  String get noSleepHistorySupport =>
      'Tus noches aparecerán aquí después de despertarte.';

  @override
  String get refreshSleepHistory => 'Actualizar el historial de sueño';

  @override
  String get refreshingSleepHistory => 'Actualizando el historial de sueño';

  @override
  String get refreshFailed =>
      'No se pudo actualizar el historial de sueño. Inténtalo de nuevo.';

  @override
  String get sessionSavedPendingSync =>
      'Guardado. Google Health se actualizará cuando pueda.';

  @override
  String get sessionDeleted => 'Sesión eliminada.';

  @override
  String get sessionSavedLocallyPermission =>
      'Guardado localmente. Permite la escritura en Google Health para sincronizarlo.';

  @override
  String get sessionAddedHealth => 'Sesión añadida a Google Health.';

  @override
  String get sessionAdded => 'Sesión añadida.';

  @override
  String get sessionSavedLocally =>
      'Sesión guardada localmente. Google Health se actualizará cuando pueda.';

  @override
  String get addSleepSession => 'Añadir una sesión de sueño';

  @override
  String get opensSession => 'Abre la sesión';

  @override
  String get anotherApp => 'Otra app';

  @override
  String get anotherAppLower => 'otra app';

  @override
  String readOnlyFrom(String app) {
    return 'Solo lectura, de $app';
  }

  @override
  String get readOnlySession => 'Sesión de solo lectura';

  @override
  String get otherSleepy3Build => 'otra compilación de Sleepy3';

  @override
  String get goalMetLower => 'objetivo cumplido';

  @override
  String get sessionTitle => 'Sesión';

  @override
  String get newSessionTitle => 'Nueva sesión';

  @override
  String get addAction => 'Añadir';

  @override
  String get fellAsleep => 'Me dormí';

  @override
  String get wokeUp => 'Me desperté';

  @override
  String wokeOn(String date) {
    return 'Me desperté el $date';
  }

  @override
  String sessionHeroSpoken(String duration, String goal, String date) {
    return '$duration, $goal, me desperté el $date';
  }

  @override
  String get nightContextTitle => 'Resumen de la noche';

  @override
  String get nightContextNotEnough => 'Aún no hay suficientes noches.';

  @override
  String nightContextDurationDelta(String delta, int nights) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights noches',
      one: '1 noche',
    );
    return '$delta frente a tu media de $_temp0';
  }

  @override
  String nightContextDurationEven(int nights) {
    String _temp0 = intl.Intl.pluralLogic(
      nights,
      locale: localeName,
      other: '$nights noches',
      one: '1 noche',
    );
    return 'Igual que tu media de $_temp0';
  }

  @override
  String nightContextBedtimeLater(String delta) {
    return 'Te acostaste $delta más tarde';
  }

  @override
  String nightContextBedtimeEarlier(String delta) {
    return 'Te acostaste $delta más temprano';
  }

  @override
  String get nightContextBedtimeEven => 'Te acostaste a tu hora media';

  @override
  String nightContextWakeLater(String delta) {
    return 'Te despertaste $delta más tarde';
  }

  @override
  String nightContextWakeEarlier(String delta) {
    return 'Te despertaste $delta más temprano';
  }

  @override
  String get nightContextWakeEven => 'Te despertaste a tu hora media';

  @override
  String get nightContextLongest => 'La sesión más larga de este rango';

  @override
  String nightContextRanked(String ordinal) {
    return '$ordinal sesión más larga de este rango';
  }

  @override
  String nightContextSplitNight(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones',
      one: '1 sesión',
    );
    return 'Una de $_temp0 de esa noche';
  }

  @override
  String get sleepGoal => 'Objetivo de sueño';

  @override
  String get sleepGoalPerNight => 'por noche';

  @override
  String sleepGoalValue(String goal) {
    return '$goal por noche';
  }

  @override
  String goalDefault(String goal) {
    return 'Tu objetivo de $goal';
  }

  @override
  String get goalMet => 'Objetivo cumplido';

  @override
  String goalOver(String delta, String goal) {
    return 'Objetivo cumplido · $delta por encima del objetivo de $goal';
  }

  @override
  String goalUnder(String delta, String goal) {
    return 'A $delta del objetivo de $goal';
  }

  @override
  String spokenGoalDefault(String goal) {
    return 'objetivo de $goal';
  }

  @override
  String get spokenGoalMet => 'objetivo cumplido';

  @override
  String spokenGoalOver(String delta, String goal) {
    return 'objetivo cumplido, $delta por encima del objetivo de $goal';
  }

  @override
  String spokenGoalUnder(String delta, String goal) {
    return '$delta por debajo del objetivo de $goal';
  }

  @override
  String sessionDateTimeSemantics(String title) {
    return '$title: fecha y hora';
  }

  @override
  String get discardChangesTitle => '¿Descartar los cambios sin guardar?';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String get discard => 'Descartar';

  @override
  String get deleteSessionTitle => '¿Eliminar la sesión?';

  @override
  String get deleteSessionAction => 'Eliminar sesión';

  @override
  String get deleteMessageHealth =>
      'Esta noche se eliminará de Google Health. También se eliminará su copia local si existe.';

  @override
  String get deleteMessageHealthAndLocal =>
      'Esta noche se eliminará de Sleepy3 y Google Health.';

  @override
  String get deleteMessageLocal => 'Esta noche se eliminará de Sleepy3.';

  @override
  String get healthNeedsPermissionTitle => 'Google Health necesita permiso';

  @override
  String get allowWriteHealth =>
      'Permite que Sleepy3 escriba datos de sueño en Google Health e inténtalo de nuevo.';

  @override
  String get allowDeleteHealth =>
      'Permite que Sleepy3 elimine esta sesión de Google Health e inténtalo de nuevo.';

  @override
  String get allowDeleteHealthShort =>
      'Permite que Sleepy3 elimine esta sesión de Google Health.';

  @override
  String get couldNotSave => 'No se pudo guardar';

  @override
  String get couldNotSaveBody =>
      'No se pudo guardar la sesión. Inténtalo de nuevo.';

  @override
  String get couldNotAdd => 'No se pudo añadir la sesión';

  @override
  String get couldNotAddBody =>
      'No se pudo añadir la sesión. Inténtalo de nuevo.';

  @override
  String get couldNotDelete => 'No se pudo eliminar';

  @override
  String get couldNotDeleteBody =>
      'No se pudo eliminar la sesión. Inténtalo de nuevo.';

  @override
  String get healthNoticeStored =>
      'Esta noche se guarda en Google Health. Al guardar se actualiza el registro de Health Connect.';

  @override
  String get healthNoticeBoth =>
      'Esta noche también está en Google Health. Al guardar se actualizan ambas copias.';

  @override
  String get healthNoticeAdded => 'Esta noche se añadirá a Google Health.';

  @override
  String readOnlyOtherBuild(String app) {
    return 'Esta sesión se creó en $app, así que no se puede editar desde esta compilación.';
  }

  @override
  String get readOnlySleepy3 => 'Esta sesión no se puede editar desde Sleepy3.';

  @override
  String readOnlyOtherApp(String app) {
    return 'Esta sesión se creó en $app, así que no se puede editar desde Sleepy3.';
  }

  @override
  String readOnlyDownloadedOtherBuild(String app) {
    return 'Esta sesión se creó en $app. Las copias descargadas no se pueden editar desde esta compilación.';
  }

  @override
  String get readOnlyDownloadedSleepy3 =>
      'Esta sesión se descargó de Google Health. Cambia a Google Health para editarla.';

  @override
  String readOnlyDownloadedOtherApp(String app) {
    return 'Esta sesión se creó en $app. Las copias descargadas no se pueden editar en Local.';
  }

  @override
  String get readOnlyDownloadedUnknown =>
      'Esta sesión se descargó de Google Health. Las copias descargadas no se pueden editar en Local.';

  @override
  String get errorEndNotAfterStart =>
      'La hora de despertar debe ser posterior a la hora de dormir.';

  @override
  String get errorTooShort =>
      'Una sesión de sueño debe durar al menos 10 minutos.';

  @override
  String get errorTooLong =>
      'Una sesión de sueño no puede durar 24 horas o más.';

  @override
  String get errorStartInTheFuture =>
      'La hora de dormir no puede estar en el futuro.';

  @override
  String get errorEndInTheFuture =>
      'La hora de despertar no puede estar en el futuro.';

  @override
  String get errorOverlapsClosedSession =>
      'Esta sesión se solapa con otra sesión de sueño.';

  @override
  String get errorOverlapsOpenSession =>
      'Esta sesión se solapa con la sesión en curso.';

  @override
  String get sendLocalHistoryTitle => '¿Enviar historial local?';

  @override
  String get copyDownloadTitle => '¿Descargar desde Google Health?';

  @override
  String get sendLocalHistoryBody =>
      'Se copiarán a Google Health las sesiones locales pendientes, incluidas las importadas desde una copia de seguridad. Tu fuente de datos seguirá siendo la misma.';

  @override
  String get sendLocalHistoryDuplicates =>
      'Las sesiones que ya añadiste manualmente a Google Health pueden aparecer dos veces.';

  @override
  String get copyDownloadBody =>
      'Añade todas las sesiones de sueño de Google Health a la copia local. Las sesiones locales no cambian. Google Health también pedirá acceso a tu historial completo; si no lo concedes, solo se descargarán los últimos 30 días.';

  @override
  String get sendHistoryAction => 'Enviar historial';

  @override
  String get copyDownloadAction => 'Descargar todo';

  @override
  String get copySendingSessions => 'Enviando sesiones…';

  @override
  String get copyDownloadingSessions => 'Descargando sesiones.';

  @override
  String get copyPleaseWait => 'Esto puede tardar un momento.';

  @override
  String get copyCouldNotDownload => 'No se pudo descargar';

  @override
  String get copyCouldNotSend => 'No se pudo enviar el historial';

  @override
  String get copySomeFailed => 'Algunas sesiones no se copiaron';

  @override
  String get copyDownloadComplete => 'Descarga completada';

  @override
  String get copySendComplete => 'Historial enviado';

  @override
  String get copyNoSessionsSent => 'No se enviaron sesiones';

  @override
  String get copyNoSessions30Days =>
      'No hay sesiones de sueño en los últimos 30 días de Google Health.';

  @override
  String get copyNoSessionsHealth =>
      'No hay sesiones de sueño en Google Health.';

  @override
  String get copyNoLocalSessions => 'No hay sesiones pendientes de enviar.';

  @override
  String copySessionsSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones enviadas a Google Health',
      one: '1 sesión enviada a Google Health',
    );
    return '$_temp0';
  }

  @override
  String copySessionsSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones omitidas',
      one: '1 sesión omitida',
    );
    return '$_temp0';
  }

  @override
  String copySessionsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones fallidas',
      one: '1 sesión fallida',
    );
    return '$_temp0';
  }

  @override
  String copySessionsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones añadidas',
      one: '1 sesión añadida',
    );
    return '$_temp0';
  }

  @override
  String copySessionsUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones actualizadas',
      one: '1 sesión actualizada',
    );
    return '$_temp0';
  }

  @override
  String copySessionsUpToDate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones ya actualizadas',
      one: '1 sesión ya actualizada',
    );
    return '$_temp0';
  }

  @override
  String copyHistoryLimited(String summary) {
    return '$summary. Solo se descargaron los últimos 30 días. Permite el historial completo en Google Health para copiar sesiones anteriores.';
  }

  @override
  String get healthUnavailable =>
      'Google Health no está disponible en este dispositivo.';

  @override
  String get healthUpdateRequired =>
      'Actualiza Health Connect para usar Google Health.';

  @override
  String get healthPermissionRead =>
      'Google Health necesita permiso para leer datos de sueño.';

  @override
  String get healthPermissionWrite =>
      'Google Health necesita permiso para escribir datos de sueño.';

  @override
  String get copyFailed => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get historyLast30Days => 'Solo están disponibles los últimos 30 días';

  @override
  String get historyLast30DaysAvailable => 'Últimos 30 días disponibles';

  @override
  String get historyLast30DaysRange => 'los últimos 30 días';

  @override
  String get historyAllowFullSupport =>
      'Permite el historial completo en Google Health para ver sesiones anteriores.';

  @override
  String get historyAllowFullAction => 'Permitir historial completo';

  @override
  String get historyPermissionDenied =>
      'Google Health necesita permiso para leer sesiones de sueño anteriores.';

  @override
  String syncBannerWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones pendientes de sincronizar',
      one: '1 sesión pendiente de sincronizar',
    );
    return '$_temp0';
  }

  @override
  String get sleepDataSourceSaveFailed =>
      'No se pudo guardar la fuente de datos de sueño.';

  @override
  String timeRangeSeparator(String from, String to) {
    return '$from – $to';
  }

  @override
  String timeRangeSpoken(String from, String to) {
    return '$from a $to';
  }

  @override
  String get historyExportDialogTitle => 'Exportar historial de sueño';

  @override
  String get historyImportDialogTitle => 'Importar historial de sueño';

  @override
  String get historyExportEmpty => 'No hay historial de sueño para exportar.';

  @override
  String get historyExportFailed =>
      'No se pudo exportar el historial de sueño. Inténtalo de nuevo.';

  @override
  String historyExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones exportadas',
      one: '1 sesión exportada',
    );
    return '$_temp0';
  }

  @override
  String get historyImportPreviewTitle => '¿Importar historial?';

  @override
  String historyImportSummary(int count, String first, String last) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones',
      one: '1 sesión',
    );
    return 'Este archivo contiene $_temp0 desde $first hasta $last.';
  }

  @override
  String historyImportNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadirán $count sesiones nuevas.',
      one: 'Se añadirá 1 sesión nueva.',
    );
    return '$_temp0';
  }

  @override
  String historyImportDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones ya están en tu historial y se omitirán.',
      one: '1 sesión ya está en tu historial y se omitirá.',
    );
    return '$_temp0';
  }

  @override
  String historyImportInvalid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pueden importar $count sesiones del archivo.',
      one: 'No se puede importar 1 sesión del archivo.',
    );
    return '$_temp0';
  }

  @override
  String get historyImportNothingNew => 'No hay nada nuevo que importar.';

  @override
  String get historyImportStaysLocal =>
      'Las sesiones importadas se guardan en este dispositivo.';

  @override
  String get historyImportAddLater =>
      'Usa Enviar historial local en la sección Google Health para enviarlas más adelante.';

  @override
  String get historyImportReadOnlyCopies =>
      'Las sesiones de Google Health se importan como copias de solo lectura.';

  @override
  String get historyImporting => 'Importando historial';

  @override
  String get historyImportCouldNotRead => 'No se pudo importar este archivo';

  @override
  String get historyImportInvalidFile =>
      'Elige un archivo de historial de sueño de Sleepy3 (.json).';

  @override
  String get historyImportNewerVersion =>
      'Este archivo lo creó una versión más reciente de Sleepy3. Actualiza la app e inténtalo de nuevo.';

  @override
  String get historyImportNoSessions =>
      'Este archivo no tiene sesiones de sueño para importar.';

  @override
  String get historyImportFailedTitle => 'No se pudo importar el historial';

  @override
  String get historyImportFailed =>
      'Algo falló al leer el archivo. Inténtalo de nuevo.';

  @override
  String get historyImportSomeFailed => 'Algunas sesiones no se importaron';

  @override
  String get historyImportComplete => 'Importación completa';

  @override
  String historyImportAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones añadidas',
      one: '1 sesión añadida',
    );
    return '$_temp0';
  }

  @override
  String historyImportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones omitidas',
      one: '1 sesión omitida',
    );
    return '$_temp0';
  }

  @override
  String historyImportFailedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones fallidas',
      one: '1 sesión fallida',
    );
    return '$_temp0';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String spokenDurationHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String spokenDurationMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String spokenDurationHoursMinutes(int hours, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours horas',
      one: '1 hora',
    );
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0 $_temp1';
  }
}
