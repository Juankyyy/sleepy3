import '../../sleep_tracking/domain/sleep_session.dart';

typedef SleepHistorySnapshot = ({
  List<SleepSession> sessions,
  DateTime? limitedSince,
});

/// Reads the finished sessions shown by Home and Stats.
///
/// There is one implementation per [SleepDataSource]; the selected source
/// decides which one the tracking controller uses. Implementations must only
/// return closed sessions and must never mix data from another source.
abstract class SleepHistoryRepository {
  const SleepHistoryRepository();

  /// Every closed session available in this source, oldest first.
  Future<List<SleepSession>> loadClosedSessions() async =>
      (await loadHistory()).sessions;

  /// Includes the lower bound of a limited read, tied to the returned rows.
  Future<SleepHistorySnapshot> loadHistory();
}
