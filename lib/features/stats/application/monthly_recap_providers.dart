import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../health/application/health_history_permission_controller.dart';
import '../../health/application/sleep_data_source_controller.dart';
import '../../health/domain/health_history_access.dart';
import '../../health/domain/sleep_data_source.dart';
import '../../settings/application/settings_providers.dart';
import '../../settings/application/sleep_goal_controller.dart';
import '../../sleep_tracking/application/sleep_tracking_controller.dart';
import '../domain/sleep_recap.dart';

/// Both the Stats button and the story read the same visible history.
final monthlyRecapProvider = Provider.autoDispose.family<SleepRecap?, DateTime>(
  (ref, endExclusive) {
    final state = ref.watch(sleepTrackingControllerProvider);
    if (state.historyStatus != SleepHistoryStatus.ready) return null;

    final source = ref.watch(sleepDataSourceProvider);
    final permission = ref.watch(healthHistoryPermissionProvider);
    final clock = ref.watch(sleepClockProvider);
    // A permission revocation can be observed before the app finishes
    // replacing its previously unrestricted list.
    final cutoff =
        state.historyLimitedSince ??
        (source == SleepDataSource.healthConnect &&
                permission != HealthHistoryAccess.authorized
            ? clock().subtract(healthConnectHistoryLimit)
            : null);
    return buildSleepRecap(
      now: endExclusive,
      sessions: state.closedSessions,
      goal: ref.watch(sleepGoalProvider),
      historyLimitedSince: cutoff,
    );
  },
);

final monthlyRecapSeenProvider = AsyncNotifierProvider.autoDispose
    .family<MonthlyRecapSeen, bool, String>(MonthlyRecapSeen.new);

class MonthlyRecapSeen extends AsyncNotifier<bool> {
  MonthlyRecapSeen(this.month);

  final String month;

  @override
  Future<bool> build() =>
      ref.watch(settingsStoreProvider).loadMonthlyRecapSeen(month);

  Future<void> markSeen() => _saveSeen(true);

  Future<void> resetForDebug() async {
    if (kDebugMode) await _saveSeen(false);
  }

  Future<void> _saveSeen(bool seen) async {
    if (state.value == seen) return;
    try {
      await ref.read(settingsStoreProvider).saveMonthlyRecapSeen(month, seen);
      if (ref.mounted) ref.invalidateSelf();
    } catch (error, stackTrace) {
      debugPrint(
        'Sleepy3: could not save the recap seen state: $error\n$stackTrace',
      );
    }
  }
}
