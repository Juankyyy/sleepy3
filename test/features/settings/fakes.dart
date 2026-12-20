import 'package:sleepy3/features/health/domain/sleep_data_source.dart';
import 'package:sleepy3/features/reminders/domain/sleep_reminder.dart';
import 'package:sleepy3/features/settings/domain/app_language.dart';
import 'package:sleepy3/features/settings/domain/app_theme_mode.dart';
import 'package:sleepy3/features/settings/domain/app_time_format.dart';
import 'package:sleepy3/features/settings/domain/settings_store.dart';
import 'package:sleepy3/features/settings/domain/sleep_start_delay.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_goal.dart';
import 'package:sleepy3/features/stats/domain/stats_summary_option.dart';
import 'package:sleepy3/features/updates/domain/update_prompt_preferences.dart';

class FakeSettingsStore implements SettingsStore {
  FakeSettingsStore({
    this.mode = AppThemeMode.system,
    this.timeFormat,
    this.language,
    this.sleepDataSource = SleepDataSource.local,
    this.sleepReminder = SleepReminder.defaults,
    this.sleepNotificationPermissionAsked = false,
    this.sleepingNotificationEnabled = true,
    this.statsSummaryOption = StatsSummaryOption.defaultOption,
    this.sleepGoal = defaultSleepGoal,
    this.updatePromptPreferences = UpdatePromptPreferences.defaults,
    this.failWrites = false,
  });

  AppThemeMode mode;
  AppTimeFormat? timeFormat;
  AppLanguage? language;
  SleepDataSource sleepDataSource;
  SleepReminder sleepReminder;
  bool sleepNotificationPermissionAsked;
  bool sleepingNotificationEnabled;
  StatsSummaryOption statsSummaryOption;
  Duration sleepGoal;
  SleepStartDelay sleepStartDelay = SleepStartDelay.none;
  UpdatePromptPreferences updatePromptPreferences;
  bool failWrites;
  int loads = 0;
  int timeFormatLoads = 0;
  int languageLoads = 0;
  int sourceLoads = 0;
  int reminderLoads = 0;
  int sleepNotificationPermissionAskedLoads = 0;
  int sleepingNotificationEnabledLoads = 0;
  int statsSummaryLoads = 0;
  int sleepGoalLoads = 0;
  int updatePromptPreferencesLoads = 0;
  final saves = <AppThemeMode>[];
  final timeFormatSaves = <AppTimeFormat>[];
  final languageSaves = <AppLanguage>[];
  final sourceSaves = <SleepDataSource>[];
  final reminderSaves = <SleepReminder>[];
  final sleepNotificationPermissionAskedSaves = <bool>[];
  final sleepingNotificationEnabledSaves = <bool>[];
  final statsSummarySaves = <StatsSummaryOption>[];
  final seenRecapMonths = <String>{};
  final sleepGoalSaves = <Duration>[];
  final updatePromptPreferencesSaves = <UpdatePromptPreferences>[];

  @override
  Future<AppThemeMode> loadThemeMode() async {
    loads++;
    return mode;
  }

  @override
  Future<bool> loadMonthlyRecapSeen(String month) async =>
      seenRecapMonths.contains(month);

  @override
  Future<void> saveMonthlyRecapSeen(String month, bool seen) async {
    if (failWrites) throw StateError('write failed');
    if (seen) {
      seenRecapMonths.add(month);
    } else {
      seenRecapMonths.remove(month);
    }
  }

  @override
  Future<void> saveThemeMode(AppThemeMode value) async {
    if (failWrites) throw StateError('write failed');
    mode = value;
    saves.add(value);
  }

  @override
  Future<AppTimeFormat?> loadTimeFormat() async {
    timeFormatLoads++;
    return timeFormat;
  }

  @override
  Future<void> saveTimeFormat(AppTimeFormat value) async {
    if (failWrites) throw StateError('write failed');
    timeFormat = value;
    timeFormatSaves.add(value);
  }

  @override
  Future<AppLanguage?> loadLanguage() async {
    languageLoads++;
    return language;
  }

  @override
  Future<void> saveLanguage(AppLanguage value) async {
    if (failWrites) throw StateError('write failed');
    language = value;
    languageSaves.add(value);
  }

  @override
  Future<SleepDataSource> loadSleepDataSource() async {
    sourceLoads++;
    return sleepDataSource;
  }

  @override
  Future<void> saveSleepDataSource(SleepDataSource value) async {
    if (failWrites) throw StateError('write failed');
    sleepDataSource = value;
    sourceSaves.add(value);
  }

  @override
  Future<SleepReminder> loadSleepReminder() async {
    reminderLoads++;
    return sleepReminder;
  }

  @override
  Future<void> saveSleepReminder(SleepReminder value) async {
    if (failWrites) throw StateError('write failed');
    sleepReminder = value;
    reminderSaves.add(value);
  }

  @override
  Future<bool> loadSleepNotificationPermissionAsked() async {
    sleepNotificationPermissionAskedLoads++;
    return sleepNotificationPermissionAsked;
  }

  @override
  Future<void> saveSleepNotificationPermissionAsked(bool value) async {
    if (failWrites) throw StateError('write failed');
    sleepNotificationPermissionAsked = value;
    sleepNotificationPermissionAskedSaves.add(value);
  }

  @override
  Future<bool> loadSleepingNotificationEnabled() async {
    sleepingNotificationEnabledLoads++;
    return sleepingNotificationEnabled;
  }

  @override
  Future<void> saveSleepingNotificationEnabled(bool value) async {
    if (failWrites) throw StateError('write failed');
    sleepingNotificationEnabled = value;
    sleepingNotificationEnabledSaves.add(value);
  }

  @override
  Future<StatsSummaryOption> loadStatsSummaryOption() async {
    statsSummaryLoads++;
    return statsSummaryOption;
  }

  @override
  Future<void> saveStatsSummaryOption(StatsSummaryOption value) async {
    if (failWrites) throw StateError('write failed');
    statsSummaryOption = value;
    statsSummarySaves.add(value);
  }

  @override
  Future<Duration> loadSleepGoal() async {
    sleepGoalLoads++;
    return sleepGoal;
  }

  @override
  Future<SleepStartDelay> loadSleepStartDelay() async => sleepStartDelay;

  @override
  Future<void> saveSleepStartDelay(SleepStartDelay value) async {
    if (failWrites) throw StateError('write failed');
    sleepStartDelay = value;
  }

  @override
  Future<void> saveSleepGoal(Duration value) async {
    if (failWrites) throw StateError('write failed');
    sleepGoal = value;
    sleepGoalSaves.add(value);
  }

  @override
  Future<UpdatePromptPreferences> loadUpdatePromptPreferences() async {
    updatePromptPreferencesLoads++;
    return updatePromptPreferences;
  }

  @override
  Future<void> saveUpdatePromptPreferences(
    UpdatePromptPreferences value,
  ) async {
    if (failWrites) throw StateError('write failed');
    updatePromptPreferences = value;
    updatePromptPreferencesSaves.add(value);
  }
}
