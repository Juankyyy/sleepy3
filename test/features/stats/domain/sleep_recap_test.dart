import 'package:flutter_test/flutter_test.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_session.dart';
import 'package:sleepy3/features/stats/domain/sleep_recap.dart';

const _goal = Duration(hours: 8);

SleepSession _night(DateTime wake, {int hours = 8}) => SleepSession(
  startedAt: wake.subtract(Duration(hours: hours)),
  endedAt: wake,
);

void main() {
  test('closes the month at midnight and uses the local wake day', () {
    final recap = buildSleepRecap(
      now: DateTime(2026, 1, 5, 10),
      goal: _goal,
      sessions: [
        _night(DateTime(2025, 11, 30, 23)),
        _night(DateTime(2025, 12, 30, 7)),
        _night(DateTime(2025, 12, 31, 7), hours: 6),
        _night(DateTime(2025, 12, 31, 16), hours: 2),
        _night(DateTime(2026, 1, 1, 0)),
        _night(DateTime(2025, 12, 29, 7), hours: 0),
        _night(DateTime(2025, 12, 29, 7), hours: -1),
        SleepSession(startedAt: DateTime(2025, 12, 29, 23)),
      ],
    );

    expect(recap.window.start, DateTime(2025, 12));
    expect(recap.window.endExclusive, DateTime(2026, 1));
    expect(recap.window.monthKey, '2025-12');
    expect(recap.window.dayCount, 31);
    expect(recap.history.nights, 2);
    expect(recap.history.total, const Duration(hours: 16));
    expect(recap.history.average, _goal);
    expect(recap.goalNights, 2);
    expect(recap.longestGoalStreak, 2);
    expect(recap.longestNight?.date, DateTime(2025, 12, 31));
    expect(recap.bedtime, isNull);
  });

  test('counts calendar days in a DST month and averages around midnight', () {
    final recap = buildSleepRecap(
      now: DateTime(2026, 4, 1),
      goal: const Duration(hours: 6),
      sessions: [
        SleepSession(
          startedAt: DateTime(2026, 3, 6, 23, 50),
          endedAt: DateTime(2026, 3, 7, 7, 50),
        ),
        SleepSession(
          startedAt: DateTime(2026, 3, 8),
          endedAt: DateTime(2026, 3, 8, 8),
        ),
        SleepSession(
          startedAt: DateTime(2026, 3, 9, 0, 10),
          endedAt: DateTime(2026, 3, 9, 8, 10),
        ),
      ],
    );

    expect(recap.window.start, DateTime(2026, 3));
    expect(recap.window.endExclusive, DateTime(2026, 4));
    expect(recap.window.dayCount, 31);
    expect(recap.bedtime, Duration.zero);
    expect(recap.wake, _goal);
    expect(recap.longestGoalStreak, 3);
  });

  test('compares whole months only with half of both months recorded', () {
    final february = [
      for (var day = 1; day <= 14; day++)
        _night(DateTime(2028, 2, day, 8), hours: 7),
    ];
    final march = [
      for (var day = 1; day <= 16; day++) _night(DateTime(2028, 3, day, 8)),
    ];
    SleepRecap build({bool addLeapNight = false, DateTime? cutoff}) =>
        buildSleepRecap(
          now: DateTime(2028, 4, 1),
          goal: _goal,
          sessions: [
            ...february,
            if (addLeapNight) _night(DateTime(2028, 2, 29, 8), hours: 7),
            ...march,
          ],
          historyLimitedSince: cutoff,
        );

    expect(build().monthlyDelta, isNull);
    expect(build(addLeapNight: true).monthlyDelta, const Duration(hours: 1));
    final limitedComparison = build(
      addLeapNight: true,
      cutoff: DateTime(2028, 2, 1, 1),
    );
    expect(limitedComparison.isPartial, isFalse);
    expect(limitedComparison.comparisonIsLimited, isTrue);
    expect(limitedComparison.monthlyDelta, isNull);

    final partial = build(addLeapNight: true, cutoff: DateTime(2028, 3, 2));
    expect(partial.isPartial, isTrue);
    expect(partial.history.nights, 15);
    expect(partial.monthlyDelta, isNull);
  });

  test(
    'does not invent figures for an empty period or one-night highlights',
    () {
      SleepRecap build(List<SleepSession> sessions) => buildSleepRecap(
        now: DateTime(2027, 1),
        goal: _goal,
        sessions: sessions,
      );

      final empty = build([]);
      expect(empty.window.start, DateTime(2026, 12));
      expect(empty.history.hasData, isFalse);
      expect(empty.history.average, isNull);

      final one = build([_night(DateTime(2026, 12, 31, 8))]);
      expect(one.history.nights, 1);
      expect(one.goalNights, 1);
      expect(one.longestNight, isNull);
      expect(one.bedtime, isNull);
    },
  );

  test(
    'reports a limited comparison even when the current month is sparse',
    () {
      final recap = buildSleepRecap(
        now: DateTime(2026, 5),
        goal: _goal,
        sessions: [_night(DateTime(2026, 4, 12, 8))],
        historyLimitedSince: DateTime(2026, 4),
      );

      expect(recap.isPartial, isFalse);
      expect(recap.comparisonIsLimited, isTrue);
      expect(recap.monthlyDelta, isNull);
    },
  );
}
