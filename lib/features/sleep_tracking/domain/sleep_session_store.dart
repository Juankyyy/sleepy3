import 'sleep_session.dart';

/// The state restored when the app starts.
class SleepSnapshot {
  const SleepSnapshot({this.openSession, this.closedSessions = const []});

  static const empty = SleepSnapshot();

  /// A session that was running when the app last closed, if any.
  final SleepSession? openSession;

  /// Every finished session, oldest first.
  ///
  /// The app no longer loads this before the first frame: Home and Stats read
  /// the selected source asynchronously. It stays available for callers that
  /// need both halves at once, such as migrations and tests.
  final List<SleepSession> closedSessions;

  /// The most recently stored closed session, used for the session line.
  SleepSession? get lastSession =>
      closedSessions.isEmpty ? null : closedSessions.last;
}

/// Persistence boundary for sleep sessions.
///
/// The controller updates its in-memory state first, then writes through this
/// interface in order, so the two buttons never wait for disk I/O.
abstract interface class SleepSessionStore {
  /// Loads the startup snapshot: the open session, if any, and every closed
  /// session ordered oldest first.
  Future<SleepSnapshot> load();

  /// The open session left behind by a crash or the last run, if any.
  ///
  /// When duplicate open rows exist, the most recent one wins, matching what
  /// [finishOpenSession] will close.
  Future<SleepSession?> loadOpenSession();

  /// Every finished session ordered oldest first.
  Future<List<SleepSession>> loadClosedSessions();

  Future<void> startSession(SleepSession session);

  /// Marks a scheduled open row as active without changing its start time.
  Future<void> activateScheduledStart(DateTime startedAt);

  /// Inserts a closed session started in Sleepy3 and returns it with its Drift
  /// row id.
  ///
  /// The row is local, so a later upload can still find it as its safety copy.
  /// [SleepSession.healthClientRecordId] is preserved when present: it is what
  /// lets a retry or an edit address the same Health Connect record. The
  /// session must be closed. With [blockHealthSync] the row is restored from a
  /// backup and only an explicit Add may upload it.
  Future<SleepSession> insertClosedSession(
    SleepSession session, {
    bool blockHealthSync = false,
  });

  /// Updates the times of a local session.
  ///
  /// Only rows started in Sleepy3 can change; downloaded rows are copies and
  /// are never written here. Returns false when [id] is not a local row or
  /// does not exist.
  ///
  /// With [markHealthPending] the row is queued for a Health Connect update by
  /// clearing its sync time. The skipped flag is always cleared so an edited
  /// session with a positive duration becomes eligible again.
  Future<bool> updateSession(
    int id,
    DateTime startedAt,
    DateTime endedAt, {
    bool markHealthPending = true,
  });

  /// Deletes a local session.
  ///
  /// Downloaded copies are never deleted here. Returns false when [id] is not a
  /// local row or does not exist.
  Future<bool> deleteSession(int id);

  /// Closes the most recent open session at [endedAt].
  ///
  /// Older open rows left behind by a crash are deleted so the history cannot
  /// grow overlapping sessions that would be uploaded to Health Connect.
  Future<void> finishOpenSession(DateTime endedAt);

  /// Moves the start of the most recent open session to [startedAt].
  ///
  /// Used to fix a sleep that has been open for [maximumRecordableSleep] or
  /// more before it is closed, so the recorded session fits the range Health
  /// Connect accepts. Returns false when there is no open row.
  Future<bool> updateOpenSessionStart(DateTime startedAt);

  /// Deletes the open session without recording it.
  ///
  /// Used by Wake when the sleep is shorter than [minimumRecordableSleep]:
  /// the row is removed instead of closed, so the history never gains a
  /// record Health Connect would reject. Open rows left behind by a crash
  /// are deleted too.
  Future<void> discardOpenSession();

  /// Deletes local closed sessions outside the recordable range that were
  /// never uploaded to Health Connect.
  ///
  /// A row is outside the range when it is shorter than [minimum] or lasts
  /// [maximum] or longer. Called once at startup to clean rows written before
  /// the limits were enforced. Synced rows, rows queued to sync and downloaded
  /// copies are never touched. Returns how many rows were deleted.
  Future<int> purgeUnrecordableSessions(Duration minimum, Duration maximum);
}
