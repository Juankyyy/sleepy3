import '../../sleep_tracking/domain/sleep_clock.dart';
import '../../sleep_tracking/domain/sleep_history.dart';
import '../../sleep_tracking/domain/sleep_session.dart';

/// A completed month in the device's local calendar.
class SleepRecapWindow {
  const SleepRecapWindow._(this.start, this.endExclusive);

  factory SleepRecapWindow.lastCompleted(DateTime now) {
    final local = now.toLocal();
    return SleepRecapWindow._(
      DateTime(local.year, local.month - 1),
      DateTime(local.year, local.month),
    );
  }

  final DateTime start;
  final DateTime endExclusive;

  String get monthKey =>
      '${start.year.toString().padLeft(4, '0')}-'
      '${start.month.toString().padLeft(2, '0')}';

  // Count calendar dates, including when local days are shorter or longer.
  int get dayCount => DateTime.utc(
    endExclusive.year,
    endExclusive.month,
    endExclusive.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;

  bool isLimitedBy(DateTime? cutoff) =>
      cutoff != null && start.isBefore(cutoff);

  SleepHistory _buildHistory(Iterable<SleepSession> sessions) =>
      buildSleepHistoryWindow(
        sessions: sessions,
        start: start,
        endExclusive: endExclusive,
      );
}

class SleepRecap {
  const SleepRecap._({
    required this.window,
    required this.history,
    required this.isPartial,
    required this.comparisonIsLimited,
    required this.goalNights,
    required this.longestGoalStreak,
    required this.bedtime,
    required this.wake,
    required this.longestNight,
    required this.monthlyDelta,
  });

  final SleepRecapWindow window;
  final SleepHistory history;
  final bool isPartial;
  final bool comparisonIsLimited;
  final int goalNights;
  final int longestGoalStreak;
  final Duration? bedtime;
  final Duration? wake;
  final SleepHistoryDay? longestNight;
  final Duration? monthlyDelta;
}

SleepRecap buildSleepRecap({
  required DateTime now,
  required Iterable<SleepSession> sessions,
  required Duration goal,
  DateTime? historyLimitedSince,
}) {
  final window = SleepRecapWindow.lastCompleted(now);
  final valid = sessions.where((session) {
    if (session.duration <= Duration.zero) return false;
    return historyLimitedSince == null ||
        !session.endedAt!.isBefore(historyLimitedSince);
  });
  final history = window._buildHistory(valid);
  final isPartial = window.isLimitedBy(historyLimitedSince);

  var goalNights = 0;
  var streak = 0;
  var longestStreak = 0;
  DateTime? laterDate;
  SleepHistoryDay? longestNight;
  for (final day in history.days) {
    final date = day.date;
    final nextDate = DateTime(date.year, date.month, date.day + 1);
    if (laterDate != nextDate || day.total < goal) streak = 0;
    if (day.total >= goal) {
      goalNights++;
      streak++;
      if (streak > longestStreak) longestStreak = streak;
    }
    laterDate = date;
    if (longestNight == null || day.total > longestNight.total) {
      longestNight = day;
    }
  }

  Duration? monthlyDelta;
  var comparisonIsLimited = false;
  if (!isPartial) {
    final previous = SleepRecapWindow.lastCompleted(window.start);
    comparisonIsLimited = previous.isLimitedBy(historyLimitedSince);
    if (!comparisonIsLimited && history.nights * 2 >= window.dayCount) {
      final previousHistory = previous._buildHistory(valid);
      if (previousHistory.nights * 2 >= previous.dayCount) {
        monthlyDelta = history.average! - previousHistory.average!;
      }
    }
  }

  final hasRhythm = history.nights >= 3;
  return SleepRecap._(
    window: window,
    history: history,
    isPartial: isPartial,
    comparisonIsLimited: comparisonIsLimited,
    goalNights: goalNights,
    longestGoalStreak: longestStreak,
    bedtime: hasRhythm
        ? summarizeSleepClockTimes(history.days.map((day) => day.bedtime!))
              .average
        : null,
    wake: hasRhythm
        ? summarizeSleepClockTimes(history.days.map((day) => day.wake!)).average
        : null,
    longestNight: history.nights >= 2 ? longestNight : null,
    monthlyDelta: monthlyDelta,
  );
}
