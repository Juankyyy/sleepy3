import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock_format.dart';
import '../../../l10n/l10n.dart';
import '../../settings/application/language_controller.dart';
import '../../settings/application/sleep_goal_controller.dart';
import '../../settings/application/time_format_controller.dart';
import '../domain/sleep_session.dart';
import '../domain/sleeping_notification_presenter.dart';
import 'sleeping_notification_enabled_controller.dart';
import 'sleeping_notification_providers.dart';
import 'sleep_tracking_providers.dart';

export 'sleeping_notification_providers.dart';

/// Owns the ongoing notification for pending and active sleep sessions.
///
/// The session start is handed to Android as the notification's chronometer
/// base, so the elapsed time keeps counting even when the app process is gone.
/// Calls are serialized: a quick Sleep/Wake cannot leave an old notification
/// visible.
class SleepingNotificationController {
  SleepingNotificationController(this._ref);

  final Ref _ref;
  Future<void> _queue = Future<void>.value();

  /// Shows the current session or cancels the notification if none exists.
  ///
  /// [allowPermissionPrompt] is true only when the user just started a sleep;
  /// app launches and resumes never open the system dialog.
  Future<void> sync({
    required SleepSession? openSession,
    SleepSession? pendingSession,
    bool allowPermissionPrompt = false,
  }) {
    final result = Completer<void>();
    final next = _queue.then((_) async {
      try {
        await _syncNow(
          openSession: openSession,
          pendingSession: pendingSession,
          allowPermissionPrompt: allowPermissionPrompt,
        );
      } catch (error, stackTrace) {
        debugPrint(
          'Sleepy3: could not update the sleep notification: '
          '$error\n$stackTrace',
        );
      }
      result.complete();
    });
    _queue = next;
    return result.future;
  }

  Future<void> _syncNow({
    required SleepSession? openSession,
    required SleepSession? pendingSession,
    required bool allowPermissionPrompt,
  }) async {
    final presenter = _ref.read(sleepingNotificationPresenterProvider);

    if (!_ref.read(sleepingNotificationEnabledProvider)) {
      await presenter.cancel();
      return;
    }

    final session = openSession ?? pendingSession;
    if (session == null) {
      await presenter.cancel();
      return;
    }

    if (!await presenter.notificationsEnabled()) {
      if (!allowPermissionPrompt) return;
      if (!await _askForPermission(presenter)) return;
    }

    final startedAt = session.startedAt;
    final countDown =
        openSession == null &&
        startedAt.isAfter(_ref.read(sleepClockProvider)());
    await presenter.show(
      startedAt: startedAt,
      copy: _copy(startedAt, countDown: countDown),
    );
  }

  /// Asks for notification permission when the user enables the notification
  /// from Settings. Returns whether notifications are now allowed.
  ///
  /// The same one-time flag as the first Sleep is used, so a previous denial is
  /// respected and the Settings row can offer the system settings instead of
  /// opening the dialog again.
  Future<bool> requestPermission() async {
    final presenter = _ref.read(sleepingNotificationPresenterProvider);
    if (await presenter.notificationsEnabled()) return true;
    return _askForPermission(presenter);
  }

  /// Opens the app's notification settings in Android.
  Future<void> openNotificationSettings() async {
    try {
      await _ref
          .read(sleepingNotificationPresenterProvider)
          .openNotificationSettings();
    } catch (error, stackTrace) {
      debugPrint(
        'Sleepy3: could not open the notification settings: '
        '$error\n$stackTrace',
      );
    }
  }

  /// Asks for notification permission once, when a sleep starts or the user
  /// enables the notification from Settings.
  ///
  /// The flag lives in `preferences`, so a denial is respected on later nights
  /// and Android never shows the dialog again from this path. The user can
  /// still enable notifications in Android settings; the next sync picks that
  /// up because [SleepingNotificationPresenter.notificationsEnabled] is read
  /// first.
  Future<bool> _askForPermission(
    SleepingNotificationPresenter presenter,
  ) async {
    final store = _ref.read(settingsStoreProvider);
    try {
      final alreadyAsked = await store.loadSleepNotificationPermissionAsked();
      if (alreadyAsked) return false;
    } catch (error, stackTrace) {
      debugPrint(
        'Sleepy3: could not read the sleep notification permission flag: '
        '$error\n$stackTrace',
      );
      return false;
    }

    final granted = await presenter.requestPermission();
    try {
      await store.saveSleepNotificationPermissionAsked(true);
    } catch (error, stackTrace) {
      debugPrint(
        'Sleepy3: could not persist the sleep notification permission flag: '
        '$error\n$stackTrace',
      );
    }
    return granted;
  }

  SleepingNotificationCopy _copy(
    DateTime startedAt, {
    required bool countDown,
  }) {
    final l10n = lookupAppLocalizations(
      _ref.read(languageControllerProvider).locale,
    );
    final timeFormat = _ref.read(timeFormatControllerProvider);
    final goal = _ref.read(sleepGoalProvider);
    final displayedTime = formatSessionTime(
      countDown ? startedAt : startedAt.add(goal),
      use24HourFormat: timeFormat.uses24HourFormat,
      localeName: l10n.localeName,
    );
    return SleepingNotificationCopy(
      countDown: countDown,
      title: countDown
          ? l10n.pendingSleepNotificationTitle
          : l10n.sleepingNotificationTitle,
      body: countDown
          ? l10n.pendingSleepNotificationBody(displayedTime)
          : l10n.sleepingNotificationBody(
              l10n.formatGoalDelta(goal),
              displayedTime,
            ),
      ongoingLabel: l10n.sleepingNotificationOngoing,
      wakeActionLabel: countDown ? '' : l10n.wakeAction,
      channelName: l10n.sleepingNotificationChannelName,
      channelDescription: l10n.sleepingNotificationChannelDescription,
    );
  }
}

final sleepingNotificationControllerProvider =
    Provider<SleepingNotificationController>(
      SleepingNotificationController.new,
    );
