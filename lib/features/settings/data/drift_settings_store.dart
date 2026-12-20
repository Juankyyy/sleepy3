import '../../health/domain/sleep_data_source.dart';
import '../../reminders/domain/sleep_reminder.dart';
import '../../sleep_tracking/data/sleepy3_database.dart';
import '../../sleep_tracking/domain/sleep_goal.dart';
import '../../stats/domain/stats_summary_option.dart';
import '../../updates/domain/update_prompt_preferences.dart';
import '../domain/app_language.dart';
import '../domain/app_theme_mode.dart';
import '../domain/app_time_format.dart';
import '../domain/settings_store.dart';
import '../domain/sleep_start_delay.dart';

/// Stores settings in the app's single Drift database.
class DriftSettingsStore implements SettingsStore {
  DriftSettingsStore(this._db);

  final Sleepy3Database _db;

  static const _themeModeKey = 'theme_mode';
  static const _timeFormatKey = 'time_format';
  static const _languageKey = 'language';
  static const _sleepDataSourceKey = 'sleep_data_source';
  static const _sleepReminderEnabledKey = 'sleep_reminder_enabled';
  static const _sleepReminderTimeKey = 'sleep_reminder_time';
  static const _sleepNotificationPermissionAskedKey =
      'sleep_notification_permission_asked';
  static const _sleepingNotificationEnabledKey =
      'sleep_status_notification_enabled';
  static const _statsSummaryOptionKey = 'stats_summary_option';
  static const _monthlyRecapSeenPrefix = 'monthly_recap_seen_';
  static const _sleepGoalMinutesKey = 'sleep_goal_minutes';
  static const _sleepStartDelayKey = 'sleep_start_delay_minutes';
  static const _updateDismissedVersionKey = 'update_prompt_dismissed_version';
  static const _updateSnoozedVersionKey = 'update_prompt_snoozed_version';
  static const _updateSnoozedUntilKey = 'update_prompt_snoozed_until';

  @override
  Future<AppThemeMode> loadThemeMode() async {
    return AppThemeMode.fromStorageValue(await _read(_themeModeKey));
  }

  @override
  Future<void> saveThemeMode(AppThemeMode mode) {
    return _write(_themeModeKey, mode.name);
  }

  @override
  Future<AppTimeFormat?> loadTimeFormat() async {
    return AppTimeFormat.fromStorageValue(await _read(_timeFormatKey));
  }

  @override
  Future<void> saveTimeFormat(AppTimeFormat format) {
    return _write(_timeFormatKey, format.name);
  }

  @override
  Future<AppLanguage?> loadLanguage() async {
    return AppLanguage.fromStorageValue(await _read(_languageKey));
  }

  @override
  Future<void> saveLanguage(AppLanguage language) {
    return _write(_languageKey, language.name);
  }

  @override
  Future<SleepDataSource> loadSleepDataSource() async {
    return SleepDataSource.fromStorageValue(await _read(_sleepDataSourceKey));
  }

  @override
  Future<void> saveSleepDataSource(SleepDataSource source) {
    return _write(_sleepDataSourceKey, source.storageValue);
  }

  @override
  Future<SleepReminder> loadSleepReminder() async {
    final enabled = await _read(_sleepReminderEnabledKey);
    final time = parseReminderTime(await _read(_sleepReminderTimeKey));
    return SleepReminder(
      enabled: enabled == 'true',
      hour: time?.hour ?? SleepReminder.defaults.hour,
      minute: time?.minute ?? SleepReminder.defaults.minute,
    );
  }

  @override
  Future<void> saveSleepReminder(SleepReminder reminder) async {
    await _write(_sleepReminderEnabledKey, reminder.enabled.toString());
    await _write(_sleepReminderTimeKey, reminder.storageValue);
  }

  @override
  Future<bool> loadSleepNotificationPermissionAsked() async {
    return await _read(_sleepNotificationPermissionAskedKey) == 'true';
  }

  @override
  Future<void> saveSleepNotificationPermissionAsked(bool asked) {
    return _write(_sleepNotificationPermissionAskedKey, asked.toString());
  }

  @override
  Future<bool> loadSleepingNotificationEnabled() async {
    return await _read(_sleepingNotificationEnabledKey) != 'false';
  }

  @override
  Future<void> saveSleepingNotificationEnabled(bool enabled) {
    return _write(_sleepingNotificationEnabledKey, enabled.toString());
  }

  @override
  Future<StatsSummaryOption> loadStatsSummaryOption() async {
    return StatsSummaryOption.fromStorageValue(
      await _read(_statsSummaryOptionKey),
    );
  }

  @override
  Future<void> saveStatsSummaryOption(StatsSummaryOption option) {
    return _write(_statsSummaryOptionKey, option.name);
  }

  @override
  Future<bool> loadMonthlyRecapSeen(String month) async {
    return await _read('$_monthlyRecapSeenPrefix$month') == 'true';
  }

  @override
  Future<void> saveMonthlyRecapSeen(String month, bool seen) {
    return _write('$_monthlyRecapSeenPrefix$month', seen.toString());
  }

  @override
  Future<Duration> loadSleepGoal() async {
    return parseSleepGoalMinutes(await _read(_sleepGoalMinutesKey));
  }

  @override
  Future<void> saveSleepGoal(Duration goal) {
    return _write(_sleepGoalMinutesKey, goal.inMinutes.toString());
  }

  @override
  Future<SleepStartDelay> loadSleepStartDelay() async {
    return SleepStartDelay.fromStorageValue(await _read(_sleepStartDelayKey));
  }

  @override
  Future<void> saveSleepStartDelay(SleepStartDelay delay) {
    return _write(_sleepStartDelayKey, delay.minutes.toString());
  }

  @override
  Future<UpdatePromptPreferences> loadUpdatePromptPreferences() async {
    final dismissedVersion = _nonEmpty(await _read(_updateDismissedVersionKey));
    final snoozedVersion = _nonEmpty(await _read(_updateSnoozedVersionKey));
    final untilMillis = int.tryParse(await _read(_updateSnoozedUntilKey) ?? '');

    return UpdatePromptPreferences(
      dismissedVersion: dismissedVersion,
      snoozedVersion: snoozedVersion,
      snoozedUntil: untilMillis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(untilMillis),
    );
  }

  @override
  Future<void> saveUpdatePromptPreferences(
    UpdatePromptPreferences preferences,
  ) async {
    await _write(
      _updateDismissedVersionKey,
      preferences.dismissedVersion ?? '',
    );
    await _write(_updateSnoozedVersionKey, preferences.snoozedVersion ?? '');
    await _write(
      _updateSnoozedUntilKey,
      preferences.snoozedUntil?.millisecondsSinceEpoch.toString() ?? '',
    );
  }

  String? _nonEmpty(String? value) {
    return value == null || value.isEmpty ? null : value;
  }

  Future<String?> _read(String key) async {
    final query = _db.select(_db.preferences)
      ..where((row) => row.settingKey.equals(key));
    final row = await query.getSingleOrNull();
    return row?.settingValue;
  }

  Future<void> _write(String key, String value) async {
    await _db
        .into(_db.preferences)
        .insertOnConflictUpdate(
          PreferencesCompanion.insert(settingKey: key, settingValue: value),
        );
  }
}
