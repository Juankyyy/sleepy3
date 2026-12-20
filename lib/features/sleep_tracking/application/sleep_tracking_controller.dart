import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../health/application/health_history_permission_controller.dart';
import '../../health/application/health_sync_controller.dart';
import '../../health/application/sleep_data_source_controller.dart';
import '../../health/application/sleep_history_controller.dart';
import '../../health/application/sleep_upload_service.dart';
import '../../health/domain/health_record_identity.dart';
import '../../health/domain/sleep_data_source.dart';
import '../../settings/application/sleep_start_delay_controller.dart';
import '../domain/session_edit.dart';
import '../domain/sleep_session.dart';
import 'sleep_session_edit_service.dart';
import 'sleep_tracking_providers.dart';

export 'sleep_tracking_providers.dart';

/// Whether the closed history is available yet.
enum SleepHistoryStatus {
  /// No load has finished or even started.
  initial,

  /// The selected source is being read.
  loading,

  /// [SleepTrackingState.closedSessions] is ready, even when it is empty.
  ready,

  /// The selected source could not be read.
  error,
}

/// What happened after a Wake tap.
enum SleepWakeOutcome {
  /// The session was closed and joined the visible history, after the Health
  /// Connect write when running in Google Health mode.
  closed,

  /// The sleep was shorter than [minimumRecordableSleep], so nothing was
  /// recorded. The sleep tracking screen confirms it with a dialog first;
  /// this outcome only happens when Wake reaches the controller through
  /// another path, such as a widget tap.
  discarded,
}

/// Owns the Sleep / Wake state machine and the closed history.
///
/// The open session always lives in Drift so it can be restored after a crash.
/// The closed list comes from the selected [SleepDataSource] and never mixes
/// both sources.
class SleepTrackingState {
  const SleepTrackingState({
    this.openSession,
    this.pendingSession,
    this.closedSessions = const [],
    this.historyStatus = SleepHistoryStatus.initial,
    this.historyError,
    this.historyLimitedSince,
  });

  static const _unset = Object();

  final SleepSession? openSession;

  /// An open row whose estimated start is still in the future.
  final SleepSession? pendingSession;

  /// Every finished session from the selected source, oldest first.
  final List<SleepSession> closedSessions;

  final SleepHistoryStatus historyStatus;

  /// The exception that made [historyStatus] [SleepHistoryStatus.error].
  final Object? historyError;

  /// The lower bound applied when the currently visible history was loaded.
  final DateTime? historyLimitedSince;

  /// The most recently stored closed session, used for the session line.
  SleepSession? get lastSession =>
      closedSessions.isEmpty ? null : closedSessions.last;

  bool get isSleeping => openSession != null;
  bool get hasTrackingSession => isSleeping || pendingSession != null;

  SleepTrackingState copyWith({
    Object? openSession = _unset,
    Object? pendingSession = _unset,
    List<SleepSession>? closedSessions,
    SleepHistoryStatus? historyStatus,
    Object? historyError = _unset,
    Object? historyLimitedSince = _unset,
  }) {
    return SleepTrackingState(
      openSession: identical(openSession, _unset)
          ? this.openSession
          : openSession as SleepSession?,
      pendingSession: identical(pendingSession, _unset)
          ? this.pendingSession
          : pendingSession as SleepSession?,
      closedSessions: closedSessions ?? this.closedSessions,
      historyStatus: historyStatus ?? this.historyStatus,
      historyError: identical(historyError, _unset)
          ? this.historyError
          : historyError,
      historyLimitedSince: identical(historyLimitedSince, _unset)
          ? this.historyLimitedSince
          : historyLimitedSince as DateTime?,
    );
  }
}

/// Owns the Sleep / Wake state machine.
///
/// Taps update [state] immediately, then persist through an ordered write
/// queue. The local row is always written, even in Google Health mode, as a
/// safety copy. The visible closed history is then refreshed without dropping
/// the rows already on screen.
class SleepTrackingController extends Notifier<SleepTrackingState> {
  Future<void> _writeQueue = Future<void>.value();
  final SleepHistoryController _history = SleepHistoryController();
  Future<void> _historyFuture = Future<void>.value();
  Timer? _pendingStartTimer;
  bool _changingPendingSession = false;

  @override
  SleepTrackingState build() {
    final initial = ref.watch(initialSleepSnapshotProvider);
    ref.onDispose(() => _pendingStartTimer?.cancel());

    // The source preference can change from Settings while this controller is
    // alive. Drop the old list immediately so a Local session is never shown
    // in Health Connect mode.
    ref.listen<SleepDataSource>(sleepDataSourceProvider, (previous, next) {
      if (previous == next || !ref.mounted) return;
      _history.invalidate();
      state = state.copyWith(
        closedSessions: const [],
        historyStatus: SleepHistoryStatus.loading,
        historyError: null,
        historyLimitedSince: null,
      );
      _historyFuture = Future<void>.microtask(() async {
        await _loadHistory();
      });
    });

    _historyFuture = Future<void>.microtask(() async {
      await _loadHistory();
    });

    final restored = initial.openSession;
    if (restored != null && restored.hasScheduledStart) {
      if (restored.startedAt.isAfter(ref.read(sleepClockProvider)())) {
        _schedulePendingStart(restored.startedAt);
        return SleepTrackingState(pendingSession: restored);
      }
      _persistScheduledActivation(restored.startedAt);
      return SleepTrackingState(
        openSession: restored.retimeStart(restored.startedAt),
      );
    }
    return SleepTrackingState(openSession: restored);
  }

  /// The load currently in flight, so tests and Retry can await it.
  Future<void> get historyLoad => _historyFuture;

  Future<void> sleep() async {
    if (state.hasTrackingSession || _changingPendingSession) return;

    final now = ref.read(sleepClockProvider)();
    final delay = ref.read(sleepStartDelayProvider).duration;
    final store = ref.read(sleepSessionStoreProvider);
    if (delay != Duration.zero) {
      final scheduledAt = DateTime.fromMillisecondsSinceEpoch(
        now.add(delay).millisecondsSinceEpoch,
        isUtc: now.isUtc,
      );
      final session = SleepSession(
        startedAt: scheduledAt,
        hasScheduledStart: true,
      );
      _changingPendingSession = true;
      try {
        await _enqueueAction(() => store.startSession(session));
        if (ref.mounted) state = state.copyWith(pendingSession: session);
      } finally {
        _changingPendingSession = false;
        if (ref.mounted) _reconcilePendingTimer();
      }
      return;
    }

    final session = SleepSession(startedAt: now);
    state = state.copyWith(openSession: session);

    await _enqueueWrite(() => store.startSession(session));
  }

  /// Activates the scheduled session without changing the stored start time.
  void refreshPendingStart() {
    final pending = state.pendingSession;
    if (pending == null || _changingPendingSession) return;

    if (pending.startedAt.isAfter(ref.read(sleepClockProvider)())) return;

    _pendingStartTimer?.cancel();
    _persistScheduledActivation(pending.startedAt);
    state = state.copyWith(
      openSession: pending.retimeStart(pending.startedAt),
      pendingSession: null,
    );
  }

  void _schedulePendingStart(DateTime startedAt) {
    _pendingStartTimer?.cancel();
    final remaining = startedAt.difference(ref.read(sleepClockProvider)());
    _pendingStartTimer = Timer(remaining, _reconcilePendingTimer);
  }

  void _reconcilePendingTimer() {
    if (_changingPendingSession) return;
    refreshPendingStart();
    final pending = state.pendingSession;
    if (pending != null) _schedulePendingStart(pending.startedAt);
  }

  void _persistScheduledActivation(DateTime startedAt) {
    final store = ref.read(sleepSessionStoreProvider);
    unawaited(_enqueueWrite(() => store.activateScheduledStart(startedAt)));
  }

  /// Cancels only if the action reaches the controller before the deadline.
  Future<bool> cancelPendingStart() async {
    refreshPendingStart();
    if (state.pendingSession == null || _changingPendingSession) return false;

    _changingPendingSession = true;
    try {
      final store = ref.read(sleepSessionStoreProvider);
      await _enqueueAction(store.discardOpenSession);
      _pendingStartTimer?.cancel();
      if (ref.mounted) state = state.copyWith(pendingSession: null);
      return true;
    } finally {
      _changingPendingSession = false;
      if (ref.mounted) _reconcilePendingTimer();
    }
  }

  Future<SleepWakeOutcome> wake() async {
    refreshPendingStart();
    final open = state.openSession;
    if (open == null) return SleepWakeOutcome.closed;

    final now = ref.read(sleepClockProvider)();
    final finished = open.finish(now);

    // A sleep outside the recordable range is never recorded, in any data
    // source mode. The sleep tracking screen asks for confirmation first (and
    // offers to fix the start of a long sleep); this also discards wake paths
    // that never had a dialog, such as a widget tap.
    if (finished.duration < minimumRecordableSleep ||
        finished.duration >= maximumRecordableSleep) {
      state = state.copyWith(openSession: null);

      final store = ref.read(sleepSessionStoreProvider);
      await _enqueueWrite(() => store.discardOpenSession());
      return SleepWakeOutcome.discarded;
    }

    final source = ref.read(sleepDataSourceProvider);

    // In Local mode the finished session can join the list immediately. In
    // Google Health mode only Health Connect is shown, so the local copy must
    // stay hidden until it is confirmed there.
    state = state.copyWith(
      openSession: null,
      closedSessions: source == SleepDataSource.local
          ? [...state.closedSessions, finished]
          : state.closedSessions,
    );

    final store = ref.read(sleepSessionStoreProvider);
    await _enqueueWrite(() => store.finishOpenSession(finished.endedAt!));

    // In Google Health mode the finished session must reach Health Connect
    // before the visible history is read again. A failure leaves the local
    // row pending; Home and Stats show the sync banner and never mix it into
    // the Health Connect list until a retry confirms it. The read keeps the
    // ready rows visible, so the summary card and the session line stay on
    // screen instead of flashing the loading card.
    if (source == SleepDataSource.healthConnect) {
      await ref
          .read(healthSyncControllerProvider.notifier)
          .uploadFinishedSession(finished);
    }

    await refreshHistory();
    return SleepWakeOutcome.closed;
  }

  /// Adds a closed session that the user entered by hand.
  ///
  /// The local row is written first in every source as the safety copy. In
  /// Local mode it joins [SleepTrackingState.closedSessions] immediately. In
  /// Google Health mode it is uploaded and the visible history is read again
  /// only after the platform confirms it; a failed upload leaves the row
  /// pending, so the Health Connect list never contains an unconfirmed local
  /// copy.
  Future<SleepSessionEditResult> createClosedSession({
    required DateTime startedAt,
    required DateTime endedAt,
  }) async {
    final now = ref.read(sleepClockProvider)();
    final errors = validateSessionEdit(
      draft: SessionEditDraft(startedAt: startedAt, endedAt: endedAt),
      now: now,
      otherClosedSessions: state.closedSessions,
      openSession: state.openSession ?? state.pendingSession,
    );
    if (errors.isNotEmpty) {
      return SleepSessionEditResult.failed(error: errors.first);
    }

    final source = ref.read(sleepDataSourceProvider);
    final draft = SleepSession(
      startedAt: startedAt,
      endedAt: endedAt,
      healthClientRecordId: sleepy3SleepClientRecordId(startedAt),
    );

    final SleepSession created;
    try {
      created = await _enqueueAction(
        () => ref.read(sleepSessionStoreProvider).insertClosedSession(draft),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'Sleepy3: could not add a manually created session: '
        '$error\n$stackTrace',
      );
      return SleepSessionEditResult.failed(error: error);
    }
    if (!ref.mounted) return SleepSessionEditResult.saved(created);

    // A source switch rebuilds the list from the new source; never inject the
    // row into the old list.
    if (ref.read(sleepDataSourceProvider) != source) {
      return SleepSessionEditResult.saved(created);
    }

    if (source == SleepDataSource.local) {
      state = state.copyWith(closedSessions: _insertClosedSession(created));
      await _refreshHealthPendingCount();
      return SleepSessionEditResult.saved(created);
    }

    final upload = await ref
        .read(healthSyncControllerProvider.notifier)
        .uploadFinishedSession(created);
    if (!ref.mounted) return SleepSessionEditResult.saved(created);

    if (upload.status == SleepUploadStatus.uploaded) {
      await reloadHistory();
      if (!ref.mounted) return SleepSessionEditResult.saved(created);
      return SleepSessionEditResult.saved(created);
    }

    // The local safety copy is queued for the next retry. The pending banner
    // and the Stats snackbar explain why the night is not visible yet.
    return SleepSessionEditResult.savedPendingSync(created);
  }

  /// Moves the start of the open session without closing it.
  ///
  /// Used when Wake finds a sleep of [maximumRecordableSleep] or more: the
  /// user can fix the start so the session fits the range Health Connect
  /// accepts, and the next Wake records it normally. The new start is checked
  /// with the same rules the editor uses, evaluated against the session Wake
  /// would close right now.
  ///
  /// Returns the first validation error, or null when the start was saved.
  Future<SessionEditError?> updateOpenSessionStart(DateTime startedAt) async {
    final open = state.openSession;
    if (open == null) return null;

    final now = ref.read(sleepClockProvider)();
    if (startedAt.isAfter(now)) return SessionEditError.startInTheFuture;

    final errors = validateSessionEdit(
      draft: SessionEditDraft(
        startedAt: startedAt,
        endedAt: now,
        originalStartedAt: open.startedAt,
      ),
      now: now,
      otherClosedSessions: state.closedSessions,
      // The open session is the draft itself, so it is not passed as an open
      // session to overlap against.
    );
    if (errors.isNotEmpty) return errors.first;

    state = state.copyWith(openSession: open.retimeStart(startedAt));

    final store = ref.read(sleepSessionStoreProvider);
    await _enqueueWrite(() => store.updateOpenSessionStart(startedAt));
    return null;
  }

  /// Saves new times for a finished session without reloading the history.
  ///
  /// The edit service decides whether Health Connect goes first or the local
  /// row does, and whether the change stays pending. Only a successful local
  /// change updates [SleepTrackingState.closedSessions].
  Future<SleepSessionEditResult> updateClosedSession({
    required SleepSession session,
    required DateTime startedAt,
    required DateTime endedAt,
  }) async {
    final source = ref.read(sleepDataSourceProvider);
    final otherClosedSessions = state.closedSessions
        .where((current) => !current.hasSameIdentityAs(session))
        .toList(growable: false);
    final openSession = state.openSession ?? state.pendingSession;

    final result = await _enqueueAction(
      () => ref
          .read(sleepSessionEditServiceProvider)
          .updateSession(
            session: session,
            startedAt: startedAt,
            endedAt: endedAt,
            source: source,
            otherClosedSessions: otherClosedSessions,
            openSession: openSession,
          ),
    );
    if (!ref.mounted) return result;

    // A source switch rebuilds the list; never apply an old-source edit to it.
    if (ref.read(sleepDataSourceProvider) == source) {
      final updated = result.session;
      if (updated != null) {
        state = state.copyWith(closedSessions: _replaceClosedSession(updated));
      }
    }
    await _refreshHealthPendingCount();
    return result;
  }

  /// Deletes a finished session without reloading the history.
  Future<SleepSessionEditResult> deleteClosedSession(
    SleepSession session,
  ) async {
    final source = ref.read(sleepDataSourceProvider);

    final result = await _enqueueAction(
      () => ref
          .read(sleepSessionEditServiceProvider)
          .deleteSession(session: session, source: source),
    );
    if (!ref.mounted) return result;

    if (result.isDeleted && ref.read(sleepDataSourceProvider) == source) {
      state = state.copyWith(
        closedSessions: List.unmodifiable(
          state.closedSessions.where(
            (current) => !current.hasSameIdentityAs(session),
          ),
        ),
      );
    }
    await _refreshHealthPendingCount();
    return result;
  }

  /// Reloads the closed history from the selected source.
  ///
  /// Used by the Retry action and by loads that must clear the visible list.
  /// The open session is untouched. The list is cleared and shows the loading
  /// state until the read finishes; use [refreshHistory] for a reload that
  /// keeps the rows visible, such as the one after Wake.
  Future<void> reloadHistory() async {
    await _startHistoryLoad();
  }

  /// Reloads the history after a backup import.
  ///
  /// The imported rows are local, so Google Health mode will not show them in
  /// its list; the read keeps that source consistent and the pending count
  /// tells Settings how many sessions are waiting for an upload.
  Future<void> reloadAfterHistoryImport() async {
    await reloadHistory();
    await _refreshHealthPendingCount();
  }

  /// Re-reads the closed history without dropping the rows already on screen.
  ///
  /// Used by the Stats pull-to-refresh and after Wake. Returns false only when
  /// the selected source failed and the visible history was kept. A load
  /// superseded by a source switch returns true because the new source's load
  /// owns the screen.
  Future<bool> refreshHistory() => _startHistoryLoad(keepVisible: true);

  Future<bool> _startHistoryLoad({bool keepVisible = false}) {
    final future = _loadHistory(keepVisible: keepVisible);
    _historyFuture = future.then<void>((_) {});
    return future;
  }

  Future<bool> _loadHistory({bool keepVisible = false}) async {
    if (!ref.mounted) return false;

    final generation = _history.begin();
    final source = ref.read(sleepDataSourceProvider);
    final preserveRows =
        keepVisible && state.historyStatus == SleepHistoryStatus.ready;

    if (!preserveRows) {
      state = state.copyWith(
        closedSessions: const [],
        historyStatus: SleepHistoryStatus.loading,
        historyError: null,
        historyLimitedSince: null,
      );
    }

    try {
      // Resolve the history grant before choosing the read window. This also
      // happens on the first load, so a grant made in Health Connect settings
      // is honoured without opening Stats first.
      if (source == SleepDataSource.healthConnect) {
        await ref.read(healthHistoryPermissionProvider.notifier).refresh();
        if (!ref.mounted || !_history.isCurrent(generation)) return true;
        if (ref.read(sleepDataSourceProvider) != source) return true;
      }

      final repository = ref.read(sleepHistoryRepositoryProvider);
      final history = await repository.loadHistory();
      if (!ref.mounted || !_history.isCurrent(generation)) return true;
      // A source switch invalidates the load; this is belt and braces for a
      // listener that has not run yet.
      if (ref.read(sleepDataSourceProvider) != source) return true;

      state = state.copyWith(
        closedSessions: List.unmodifiable(history.sessions),
        historyStatus: SleepHistoryStatus.ready,
        historyError: null,
        historyLimitedSince: history.limitedSince,
      );
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted || !_history.isCurrent(generation)) return true;
      if (ref.read(sleepDataSourceProvider) != source) return true;

      debugPrint('Sleepy3: could not load sleep history: $error\n$stackTrace');
      if (preserveRows) {
        // The pull-to-refresh keeps the visible history and reports the
        // failure through its own surface.
        return false;
      }
      state = state.copyWith(
        closedSessions: const [],
        historyStatus: SleepHistoryStatus.error,
        historyError: error,
      );
      return false;
    }
  }

  List<SleepSession> _insertClosedSession(SleepSession inserted) {
    final sessions = <SleepSession>[...state.closedSessions, inserted]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return List.unmodifiable(sessions);
  }

  List<SleepSession> _replaceClosedSession(SleepSession updated) {
    final sessions = <SleepSession>[];
    var replaced = false;

    for (final current in state.closedSessions) {
      if (!replaced && current.hasSameIdentityAs(updated)) {
        sessions.add(updated);
        replaced = true;
      } else {
        sessions.add(current);
      }
    }
    if (!replaced) sessions.add(updated);

    sessions.sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return List.unmodifiable(sessions);
  }

  Future<void> _refreshHealthPendingCount() async {
    if (!ref.mounted) return;
    await ref.read(healthSyncControllerProvider.notifier).refreshPendingCount();
  }

  Future<void> _enqueueWrite(Future<void> Function() action) {
    final next = _writeQueue.then((_) => action()).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      // A failed write must not take down the UI or block the next tap.
      // TODO: surface this in the UI once there is an error surface.
      debugPrint('Sleepy3: could not persist session: $error\n$stackTrace');
    });
    _writeQueue = next;
    return next;
  }

  /// Runs an action after every earlier write and forwards its result or error.
  ///
  /// The queue always keeps running, but unlike [_enqueueWrite] this variant
  /// does not hide failures: the edit and delete results must reach the editor.
  Future<T> _enqueueAction<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}

final sleepTrackingControllerProvider =
    NotifierProvider<SleepTrackingController, SleepTrackingState>(
      SleepTrackingController.new,
    );
