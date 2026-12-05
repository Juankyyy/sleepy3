import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleepy3/features/health/application/health_connect_gateway_provider.dart';
import 'package:sleepy3/features/health/application/health_sync_controller.dart';
import 'package:sleepy3/features/health/application/health_sync_store_provider.dart';
import 'package:sleepy3/features/health/application/sleep_data_source_controller.dart';
import 'package:sleepy3/features/health/domain/health_connect_gateway.dart';
import 'package:sleepy3/features/health/domain/health_history_access.dart';
import 'package:sleepy3/features/health/domain/health_sleep_session.dart';
import 'package:sleepy3/features/health/domain/sleep_data_source.dart';
import 'package:sleepy3/features/settings/application/sleep_start_delay_controller.dart';
import 'package:sleepy3/features/settings/application/theme_mode_controller.dart';
import 'package:sleepy3/features/settings/domain/sleep_start_delay.dart';
import 'package:sleepy3/features/sleep_tracking/application/sleep_session_edit_service.dart';
import 'package:sleepy3/features/sleep_tracking/application/sleep_tracking_controller.dart';
import 'package:sleepy3/features/sleep_tracking/domain/session_edit.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_session.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_session_store.dart';

import '../../health/fakes.dart';
import '../../settings/fakes.dart';
import '../fakes.dart';

void main() {
  group('SleepTrackingController', () {
    late DateTime now;
    late FakeSleepSessionStore store;
    late FakeHealthConnectGateway gateway;
    late FakeHealthSyncStore syncStore;
    late FakeSettingsStore settingsStore;
    late ProviderContainer container;
    late SleepTrackingController controller;

    SleepSession closed(DateTime start, DateTime end) =>
        SleepSession(startedAt: start, endedAt: end);

    void create({
      SleepSnapshot storeSnapshot = SleepSnapshot.empty,
      SleepSnapshot initial = SleepSnapshot.empty,
      SleepDataSource source = SleepDataSource.local,
      SleepStartDelay delay = SleepStartDelay.none,
      DateTime? clockTime,
      FakeHealthConnectGateway? healthGateway,
      FakeHealthSyncStore? healthSyncStore,
    }) {
      now = clockTime ?? DateTime(2026, 10, 20, 22, 30);
      store = FakeSleepSessionStore(snapshot: storeSnapshot);
      gateway = healthGateway ?? FakeHealthConnectGateway();
      syncStore = healthSyncStore ?? FakeHealthSyncStore();
      settingsStore = FakeSettingsStore(sleepDataSource: source);
      container = ProviderContainer.test(
        overrides: [
          sleepClockProvider.overrideWithValue(() => now),
          sleepSessionStoreProvider.overrideWithValue(store),
          initialSleepSnapshotProvider.overrideWithValue(initial),
          initialSleepDataSourceProvider.overrideWithValue(source),
          initialSleepStartDelayProvider.overrideWithValue(delay),
          healthConnectGatewayProvider.overrideWithValue(gateway),
          healthSyncStoreProvider.overrideWithValue(syncStore),
          settingsStoreProvider.overrideWithValue(settingsStore),
        ],
      );
      controller = container.read(sleepTrackingControllerProvider.notifier);
    }

    test('starts awake with no previous session', () async {
      create();
      await controller.historyLoad;

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.isSleeping, isFalse);
      expect(state.openSession, isNull);
      expect(state.lastSession, isNull);
      expect(state.closedSessions, isEmpty);
      expect(state.historyStatus, SleepHistoryStatus.ready);
    });

    test('loads local history from the store and marks it ready', () async {
      final session = closed(
        DateTime(2026, 10, 19, 23),
        DateTime(2026, 10, 20, 7),
      );
      create(storeSnapshot: SleepSnapshot(closedSessions: [session]));

      expect(
        container.read(sleepTrackingControllerProvider).historyStatus,
        SleepHistoryStatus.initial,
      );

      await controller.historyLoad;

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.historyStatus, SleepHistoryStatus.ready);
      expect(state.closedSessions, [session]);
      expect(store.closedLoads, 1);
    });

    test('stays loading while the source is being read', () async {
      now = DateTime(2026, 10, 20, 22, 30);
      store = FakeSleepSessionStore();
      store.closedLoadGate = Completer<void>();
      settingsStore = FakeSettingsStore();
      gateway = FakeHealthConnectGateway();
      container = ProviderContainer.test(
        overrides: [
          sleepClockProvider.overrideWithValue(() => now),
          sleepSessionStoreProvider.overrideWithValue(store),
          initialSleepDataSourceProvider.overrideWithValue(
            SleepDataSource.local,
          ),
          healthConnectGatewayProvider.overrideWithValue(gateway),
          settingsStoreProvider.overrideWithValue(settingsStore),
        ],
      );
      controller = container.read(sleepTrackingControllerProvider.notifier);

      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(sleepTrackingControllerProvider).historyStatus,
        SleepHistoryStatus.loading,
      );

      store.closedLoadGate!.complete();
      await controller.historyLoad;
      expect(
        container.read(sleepTrackingControllerProvider).historyStatus,
        SleepHistoryStatus.ready,
      );
    });

    test('reports an error and recovers on retry', () async {
      now = DateTime(2026, 10, 20, 22, 30);
      store = FakeSleepSessionStore()..closedLoadError = StateError('nope');
      settingsStore = FakeSettingsStore();
      container = ProviderContainer.test(
        overrides: [
          sleepClockProvider.overrideWithValue(() => now),
          sleepSessionStoreProvider.overrideWithValue(store),
          initialSleepDataSourceProvider.overrideWithValue(
            SleepDataSource.local,
          ),
          healthConnectGatewayProvider.overrideWithValue(
            FakeHealthConnectGateway(),
          ),
          settingsStoreProvider.overrideWithValue(settingsStore),
        ],
      );
      controller = container.read(sleepTrackingControllerProvider.notifier);

      await controller.historyLoad;
      var state = container.read(sleepTrackingControllerProvider);
      expect(state.historyStatus, SleepHistoryStatus.error);
      expect(state.historyError, isA<StateError>());
      expect(state.closedSessions, isEmpty);

      store.closedLoadError = null;
      store.snapshot = SleepSnapshot(
        closedSessions: [
          closed(DateTime(2026, 10, 19, 23), DateTime(2026, 10, 20, 7)),
        ],
      );
      await controller.reloadHistory();

      state = container.read(sleepTrackingControllerProvider);
      expect(state.historyStatus, SleepHistoryStatus.ready);
      expect(state.historyError, isNull);
      expect(state.closedSessions, hasLength(1));
    });

    test('sleep opens a session and persists it', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.isSleeping, isTrue);
      expect(state.openSession?.startedAt, now);
      expect(state.openSession?.isOpen, isTrue);
      expect(store.starts.single.startedAt, now);
    });

    test('a second sleep tap does not overwrite the start time', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();
      now = now.add(const Duration(minutes: 30));
      await controller.sleep();

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.openSession?.startedAt, DateTime(2026, 10, 20, 22, 30));
      expect(store.starts, hasLength(1));
    });

    test(
      'delayed sleep records only the time after the scheduled start',
      () async {
        create(delay: SleepStartDelay.ten);
        await controller.historyLoad;
        final scheduledAt = now.add(const Duration(minutes: 10));

        await controller.sleep();
        await controller.sleep();
        var state = container.read(sleepTrackingControllerProvider);
        expect(state.isSleeping, isFalse);
        expect(state.pendingSession?.startedAt, scheduledAt);
        expect(store.starts.single.startedAt, scheduledAt);
        expect(state.closedSessions, isEmpty);

        now = now.add(const Duration(hours: 8));
        expect(await controller.wake(), SleepWakeOutcome.closed);
        state = container.read(sleepTrackingControllerProvider);
        expect(state.pendingSession, isNull);
        expect(state.lastSession?.startedAt, scheduledAt);
        expect(
          state.lastSession?.duration,
          const Duration(hours: 7, minutes: 50),
        );
      },
    );

    test('restores a future start and can cancel it before tracking', () async {
      final scheduled = SleepSnapshot(
        openSession: SleepSession(
          startedAt: DateTime(2026, 10, 20, 22, 40),
          hasScheduledStart: true,
        ),
      );
      create(initial: scheduled, storeSnapshot: scheduled);
      await controller.historyLoad;
      expect(
        container.read(sleepTrackingControllerProvider).pendingSession,
        scheduled.openSession,
      );

      expect(await controller.cancelPendingStart(), isTrue);
      now = now.add(const Duration(hours: 8));
      controller.refreshPendingStart();
      final state = container.read(sleepTrackingControllerProvider);
      expect(state.hasTrackingSession, isFalse);
      expect(state.closedSessions, isEmpty);
      expect(await store.loadOpenSession(), isNull);
    });

    test(
      'resuming at the scheduled time makes cancellation unavailable',
      () async {
        create(delay: SleepStartDelay.ten);
        await controller.historyLoad;
        await controller.sleep();
        now = now.add(const Duration(minutes: 10));

        expect(await controller.cancelPendingStart(), isFalse);
        final state = container.read(sleepTrackingControllerProvider);
        expect(state.pendingSession, isNull);
        expect(state.openSession?.startedAt, now);
      },
    );

    test(
      'a scheduled session restored after its deadline stays active',
      () async {
        final scheduledAt = DateTime(2026, 10, 20, 22, 40);
        final scheduled = SleepSnapshot(
          openSession: SleepSession(
            startedAt: scheduledAt,
            hasScheduledStart: true,
          ),
        );
        create(
          initial: scheduled,
          storeSnapshot: scheduled,
          clockTime: scheduledAt.add(const Duration(minutes: 1)),
        );
        await controller.historyLoad;
        final persisted = store.snapshot;
        expect(persisted.openSession?.hasScheduledStart, isFalse);

        create(initial: persisted, storeSnapshot: persisted);
        await controller.historyLoad;
        expect(await controller.cancelPendingStart(), isFalse);
        expect(
          container
              .read(sleepTrackingControllerProvider)
              .openSession
              ?.startedAt,
          scheduledAt,
        );
      },
    );

    test(
      'wake closes the session, records its duration and persists',
      () async {
        create();
        await controller.historyLoad;
        await controller.sleep();
        now = now.add(const Duration(hours: 7, minutes: 45));
        final outcome = await controller.wake();

        final state = container.read(sleepTrackingControllerProvider);
        expect(outcome, SleepWakeOutcome.closed);
        expect(state.isSleeping, isFalse);
        expect(state.openSession, isNull);
        expect(
          state.lastSession?.duration,
          const Duration(hours: 7, minutes: 45),
        );
        expect(store.finishes.single, now);
        expect(state.closedSessions, hasLength(1));
        expect(
          state.closedSessions.single.duration,
          state.lastSession?.duration,
        );
      },
    );

    test(
      'wake refreshes the history without dropping the visible rows',
      () async {
        create();
        await controller.historyLoad;
        await controller.sleep();
        now = now.add(const Duration(hours: 8));
        store.closedLoadGate = Completer<void>();

        final wake = controller.wake();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(store.closedLoads, 2);
        var state = container.read(sleepTrackingControllerProvider);
        expect(state.historyStatus, SleepHistoryStatus.ready);
        expect(state.closedSessions, hasLength(1));
        expect(state.lastSession?.duration, const Duration(hours: 8));

        store.closedLoadGate!.complete();
        expect(await wake, SleepWakeOutcome.closed);
        state = container.read(sleepTrackingControllerProvider);
        expect(state.historyStatus, SleepHistoryStatus.ready);
        expect(state.closedSessions, hasLength(1));
      },
    );

    test('a sleep exactly at the recordable minimum is recorded', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();
      now = now.add(minimumRecordableSleep);
      final outcome = await controller.wake();

      final state = container.read(sleepTrackingControllerProvider);
      expect(outcome, SleepWakeOutcome.closed);
      expect(state.lastSession?.duration, minimumRecordableSleep);
      expect(store.finishes.single, now);
      expect(store.discards, 0);
    });

    test('a sleep under the recordable minimum is discarded', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();
      now = now.add(const Duration(minutes: 5));
      final outcome = await controller.wake();

      final state = container.read(sleepTrackingControllerProvider);
      expect(outcome, SleepWakeOutcome.discarded);
      expect(state.isSleeping, isFalse);
      expect(state.lastSession, isNull);
      expect(state.closedSessions, isEmpty);
      expect(store.finishes, isEmpty);
      expect(store.discards, 1);
    });

    test('a sleep of 24 hours or more is discarded', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();
      now = now.add(maximumRecordableSleep);
      final outcome = await controller.wake();

      final state = container.read(sleepTrackingControllerProvider);
      expect(outcome, SleepWakeOutcome.discarded);
      expect(state.isSleeping, isFalse);
      expect(state.lastSession, isNull);
      expect(store.finishes, isEmpty);
      expect(store.discards, 1);
    });

    test('a sleep just under 24 hours is recorded', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();
      final almostADay = maximumRecordableSleep - const Duration(minutes: 1);
      now = now.add(almostADay);
      final outcome = await controller.wake();

      final state = container.read(sleepTrackingControllerProvider);
      expect(outcome, SleepWakeOutcome.closed);
      expect(state.lastSession?.duration, almostADay);
      expect(store.finishes, hasLength(1));
      expect(store.discards, 0);
    });

    test('updateOpenSessionStart fixes a long sleep before waking', () async {
      final open = SleepSession(startedAt: DateTime(2026, 10, 19, 22, 30));
      create(
        initial: SleepSnapshot(openSession: open),
        storeSnapshot: SleepSnapshot(openSession: open),
      );
      await controller.historyLoad;

      // The clock is 24 hours after the start, so Wake alone would discard it.
      final newStart = DateTime(2026, 10, 20, 22);
      final error = await controller.updateOpenSessionStart(newStart);

      expect(error, isNull);
      expect(store.retimedStarts, [newStart]);
      expect(
        container.read(sleepTrackingControllerProvider).openSession?.startedAt,
        newStart,
      );

      final outcome = await controller.wake();

      expect(outcome, SleepWakeOutcome.closed);
      expect(store.finishes.single, now);
      expect(store.discards, 0);
      expect(
        container.read(sleepTrackingControllerProvider).lastSession?.duration,
        const Duration(minutes: 30),
      );
    });

    test('updateOpenSessionStart rejects a start that is too recent', () async {
      final open = SleepSession(startedAt: DateTime(2026, 10, 19, 22, 30));
      create(
        initial: SleepSnapshot(openSession: open),
        storeSnapshot: SleepSnapshot(openSession: open),
      );
      await controller.historyLoad;

      final error = await controller.updateOpenSessionStart(
        now.subtract(const Duration(minutes: 5)),
      );

      expect(error, SessionEditError.tooShort);
      expect(store.retimedStarts, isEmpty);
      expect(
        container.read(sleepTrackingControllerProvider).openSession?.startedAt,
        open.startedAt,
      );
    });

    test('updateOpenSessionStart rejects a future start', () async {
      final open = SleepSession(startedAt: DateTime(2026, 10, 19, 22, 30));
      create(
        initial: SleepSnapshot(openSession: open),
        storeSnapshot: SleepSnapshot(openSession: open),
      );
      await controller.historyLoad;

      final error = await controller.updateOpenSessionStart(
        now.add(const Duration(minutes: 5)),
      );

      expect(error, SessionEditError.startInTheFuture);
      expect(store.retimedStarts, isEmpty);
    });

    test(
      'updateOpenSessionStart rejects a start that overlaps a closed session',
      () async {
        final other = closed(
          DateTime(2026, 10, 20, 20),
          DateTime(2026, 10, 20, 21),
        );
        final open = SleepSession(startedAt: DateTime(2026, 10, 20, 21, 30));
        create(
          initial: SleepSnapshot(openSession: open),
          storeSnapshot: SleepSnapshot(
            openSession: open,
            closedSessions: [other],
          ),
        );
        await controller.historyLoad;

        final error = await controller.updateOpenSessionStart(
          DateTime(2026, 10, 20, 20, 30),
        );

        expect(error, SessionEditError.overlapsClosedSession);
        expect(store.retimedStarts, isEmpty);
        expect(
          container
              .read(sleepTrackingControllerProvider)
              .openSession
              ?.startedAt,
          open.startedAt,
        );
      },
    );

    test('wake without an open session is a no-op', () async {
      create();
      await controller.historyLoad;
      await controller.wake();

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.isSleeping, isFalse);
      expect(state.lastSession, isNull);
      expect(store.finishes, isEmpty);
    });

    test(
      'clock skew discards the session instead of a negative duration',
      () async {
        create();
        await controller.historyLoad;
        await controller.sleep();
        final startedAt = now;
        now = now.subtract(const Duration(minutes: 5));
        await controller.wake();

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.isSleeping, isFalse);
        expect(state.lastSession, isNull);
        expect(state.closedSessions, isEmpty);
        expect(store.finishes, isEmpty);
        expect(store.discards, 1);
        expect(store.starts.single.startedAt, startedAt);
      },
    );

    test('a wake tap right after sleep runs after the start write', () async {
      create();
      await controller.historyLoad;
      final sleeping = controller.sleep();
      SleepWakeOutcome? wakeOutcome;
      final waking = controller.wake().then((outcome) => wakeOutcome = outcome);
      await Future.wait([sleeping, waking]);

      final state = container.read(sleepTrackingControllerProvider);
      expect(wakeOutcome, SleepWakeOutcome.discarded);
      expect(state.isSleeping, isFalse);
      expect(state.lastSession, isNull);
      expect(store.starts, hasLength(1));
      expect(store.finishes, isEmpty);
      expect(store.discards, 1);
    });

    test('restores an open session from the startup snapshot', () async {
      final startedAt = DateTime(2026, 10, 20, 23, 10);
      create(
        initial: SleepSnapshot(openSession: SleepSession(startedAt: startedAt)),
      );
      await controller.historyLoad;

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.isSleeping, isTrue);
      expect(state.openSession?.startedAt, startedAt);
      expect(state.lastSession, isNull);
    });

    test('restores the last finished session from the local history', () async {
      final session = closed(
        DateTime(2026, 10, 19, 23),
        DateTime(2026, 10, 20, 7),
      );
      create(storeSnapshot: SleepSnapshot(closedSessions: [session]));
      await controller.historyLoad;

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.isSleeping, isFalse);
      expect(state.lastSession?.duration, const Duration(hours: 8));
    });

    test('keeps closed sessions across Sleep', () async {
      final recent = closed(
        DateTime(2026, 10, 19, 23),
        DateTime(2026, 10, 20, 7),
      );
      create(storeSnapshot: SleepSnapshot(closedSessions: [recent]));
      await controller.historyLoad;

      await controller.sleep();

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.isSleeping, isTrue);
      expect(state.closedSessions, [recent]);
    });

    test('Google Health reads only Health Connect sessions', () async {
      final local = closed(
        DateTime(2026, 10, 18, 23),
        DateTime(2026, 10, 19, 7),
      );
      final health = HealthSleepSession(
        uuid: 'health-1',
        startedAt: DateTime(2026, 10, 19, 23),
        endedAt: DateTime(2026, 10, 20, 6),
        sourceName: 'Other app',
      );
      create(
        storeSnapshot: SleepSnapshot(closedSessions: [local]),
        source: SleepDataSource.healthConnect,
        healthGateway: FakeHealthConnectGateway(sessions: [health]),
      );
      await controller.historyLoad;

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.historyStatus, SleepHistoryStatus.ready);
      expect(state.closedSessions.single.startedAt, health.startedAt);
      expect(state.closedSessions.single.endedAt, health.endedAt);
      expect(store.closedLoads, 0);
      expect(gateway.lastReadFrom, isNotNull);
    });

    test(
      'Google Health limits the history to 30 days without access',
      () async {
        final old = HealthSleepSession(
          uuid: 'old',
          startedAt: DateTime(2026, 8, 1, 22),
          endedAt: DateTime(2026, 8, 2, 6),
        );
        create(
          source: SleepDataSource.healthConnect,
          healthGateway: FakeHealthConnectGateway(sessions: [old]),
        );
        await controller.historyLoad;

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.historyStatus, SleepHistoryStatus.ready);
        expect(state.closedSessions, isEmpty);
        expect(gateway.lastReadFrom, now.subtract(healthConnectHistoryLimit));
      },
    );

    test('Google Health reads older sessions with history access', () async {
      final old = HealthSleepSession(
        uuid: 'old',
        startedAt: DateTime(2026, 8, 1, 22),
        endedAt: DateTime(2026, 8, 2, 6),
      );
      create(
        source: SleepDataSource.healthConnect,
        healthGateway: FakeHealthConnectGateway(
          sessions: [old],
          historyPermission: true,
        ),
      );
      await controller.historyLoad;

      final state = container.read(sleepTrackingControllerProvider);
      expect(state.closedSessions.single.startedAt, old.startedAt);
      expect(state.closedSessions.single.endedAt, old.endedAt);
      expect(gateway.lastReadFrom, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('switching source clears and reloads without mixing', () async {
      final local = closed(
        DateTime(2026, 10, 18, 23),
        DateTime(2026, 10, 19, 7),
      );
      final health = HealthSleepSession(
        uuid: 'health-1',
        startedAt: DateTime(2026, 10, 19, 23),
        endedAt: DateTime(2026, 10, 20, 6),
      );
      create(
        storeSnapshot: SleepSnapshot(closedSessions: [local]),
        healthGateway: FakeHealthConnectGateway(sessions: [health]),
      );
      await controller.historyLoad;
      expect(container.read(sleepTrackingControllerProvider).closedSessions, [
        local,
      ]);

      await container
          .read(sleepDataSourceProvider.notifier)
          .select(SleepDataSource.healthConnect);

      // The local list disappears before the Health Connect result arrives.
      var state = container.read(sleepTrackingControllerProvider);
      expect(state.closedSessions, isEmpty);
      expect(state.historyStatus, SleepHistoryStatus.loading);

      await controller.historyLoad;
      state = container.read(sleepTrackingControllerProvider);
      expect(state.closedSessions.single.startedAt, health.startedAt);
      expect(state.closedSessions.single.endedAt, health.endedAt);

      await container
          .read(sleepDataSourceProvider.notifier)
          .select(SleepDataSource.local);
      await controller.historyLoad;

      state = container.read(sleepTrackingControllerProvider);
      expect(state.closedSessions, [local]);
    });

    test('wake in Google Health uploads the session and shows it', () async {
      final startedAt = DateTime(2026, 10, 20, 22, 30);
      final open = SleepSession(startedAt: startedAt);
      final previous = HealthSleepSession(
        uuid: 'previous',
        startedAt: DateTime(2026, 10, 19, 23),
        endedAt: DateTime(2026, 10, 20, 6),
      );
      final wakeAt = startedAt.add(const Duration(hours: 7));
      final sync = FakeHealthSyncStore()..addLocal(open.finish(wakeAt));
      create(
        initial: SleepSnapshot(openSession: open),
        storeSnapshot: SleepSnapshot(openSession: open),
        source: SleepDataSource.healthConnect,
        healthGateway: FakeHealthConnectGateway(sessions: [previous]),
        healthSyncStore: sync,
      );
      now = wakeAt;
      await controller.historyLoad;

      await controller.wake();

      var state = container.read(sleepTrackingControllerProvider);
      expect(store.finishes.single, now);
      expect(state.isSleeping, isFalse);
      expect(gateway.writes.single.startedAt, startedAt);
      expect(gateway.writes.single.endedAt, now);
      expect(
        gateway.writes.single.clientRecordId,
        'sleepy3-${startedAt.millisecondsSinceEpoch}',
      );
      expect(sync.rows.single.healthSyncedAt, now);
      expect(
        sync.rows.single.healthRecordId,
        'fake-sleepy3-${startedAt.millisecondsSinceEpoch}',
      );
      expect(state.closedSessions, hasLength(2));
      expect(state.lastSession?.startedAt, startedAt);
      expect(state.lastSession?.endedAt, now);
      expect(container.read(healthSyncControllerProvider).pendingCount, 0);

      // The local copy is still there for Local mode.
      await container
          .read(sleepDataSourceProvider.notifier)
          .select(SleepDataSource.local);
      await controller.historyLoad;

      state = container.read(sleepTrackingControllerProvider);
      expect(state.closedSessions, hasLength(1));
      expect(state.lastSession?.startedAt, startedAt);
      expect(state.lastSession?.endedAt, now);
    });

    test(
      'a failed upload leaves the session pending and retry is idempotent',
      () async {
        final startedAt = DateTime(2026, 10, 20, 22, 30);
        final open = SleepSession(startedAt: startedAt);
        final previous = HealthSleepSession(
          uuid: 'previous',
          startedAt: DateTime(2026, 10, 19, 23),
          endedAt: DateTime(2026, 10, 20, 6),
        );
        final wakeAt = startedAt.add(const Duration(hours: 7));
        final sync = FakeHealthSyncStore()..addLocal(open.finish(wakeAt));
        final failingGateway = FakeHealthConnectGateway(sessions: [previous])
          ..writeError = StateError('Health Connect is offline');
        create(
          initial: SleepSnapshot(openSession: open),
          storeSnapshot: SleepSnapshot(openSession: open),
          source: SleepDataSource.healthConnect,
          healthGateway: failingGateway,
          healthSyncStore: sync,
        );
        now = wakeAt;
        await controller.historyLoad;

        await controller.wake();

        var state = container.read(sleepTrackingControllerProvider);
        var syncState = container.read(healthSyncControllerProvider);
        expect(state.closedSessions, hasLength(1));
        expect(state.closedSessions.single.startedAt, previous.startedAt);
        expect(sync.rows.single.healthSyncedAt, isNull);
        expect(syncState.pendingCount, 1);
        expect(syncState.lastError, isNotNull);

        failingGateway.writeError = null;
        final syncController = container.read(
          healthSyncControllerProvider.notifier,
        );
        var batch = await syncController.retryPending();
        expect(batch.uploaded, 1);
        expect(batch.failed, 0);
        expect(sync.rows.single.healthSyncedAt, now);
        expect(failingGateway.writes, hasLength(2));
        expect(
          failingGateway.writes.first.clientRecordId,
          failingGateway.writes.last.clientRecordId,
        );

        await controller.reloadHistory();
        state = container.read(sleepTrackingControllerProvider);
        syncState = container.read(healthSyncControllerProvider);
        expect(state.closedSessions, hasLength(2));
        expect(state.lastSession?.startedAt, startedAt);
        expect(syncState.pendingCount, 0);

        batch = await syncController.retryPending();
        expect(batch.total, 0);
        expect(failingGateway.writes, hasLength(2));
      },
    );

    test(
      'a short sleep in Google Health is discarded without a write',
      () async {
        final startedAt = DateTime(2026, 10, 20, 22, 30);
        final open = SleepSession(startedAt: startedAt);
        create(
          initial: SleepSnapshot(openSession: open),
          storeSnapshot: SleepSnapshot(openSession: open),
          source: SleepDataSource.healthConnect,
        );
        await controller.historyLoad;

        final outcome = await controller.wake();

        final state = container.read(sleepTrackingControllerProvider);
        expect(outcome, SleepWakeOutcome.discarded);
        expect(gateway.writes, isEmpty);
        expect(store.finishes, isEmpty);
        expect(store.discards, 1);
        expect(state.isSleeping, isFalse);
        expect(state.closedSessions, isEmpty);
        expect(container.read(healthSyncControllerProvider).pendingCount, 0);
      },
    );

    test('a revoked permission keeps the session pending', () async {
      final startedAt = DateTime(2026, 10, 20, 22, 30);
      final open = SleepSession(startedAt: startedAt);
      final wakeAt = startedAt.add(const Duration(hours: 7));
      final sync = FakeHealthSyncStore()..addLocal(open.finish(wakeAt));
      final revokedGateway = FakeHealthConnectGateway(
        readPermission: false,
        writePermission: false,
      )..writeError = StateError('Permission denied');
      create(
        initial: SleepSnapshot(openSession: open),
        storeSnapshot: SleepSnapshot(openSession: open),
        source: SleepDataSource.healthConnect,
        healthGateway: revokedGateway,
        healthSyncStore: sync,
      );
      now = wakeAt;
      await controller.historyLoad;

      await controller.wake();

      final syncState = container.read(healthSyncControllerProvider);
      expect(sync.rows.single.healthSyncedAt, isNull);
      expect(syncState.pendingCount, 1);
      expect(
        syncState.connection,
        HealthConnectConnectionStatus.permissionNeeded,
      );
    });

    test('wake in Local mode never writes to Health Connect', () async {
      create();
      await controller.historyLoad;
      await controller.sleep();
      now = now.add(const Duration(hours: 8));

      await controller.wake();

      expect(gateway.writes, isEmpty);
      expect(syncStore.pendingCountLoads, 0);
    });

    group('manual session creation', () {
      final start = DateTime(2026, 10, 19, 23);
      final end = DateTime(2026, 10, 20, 7);

      test('adds a closed session to the local history immediately', () async {
        create();
        await controller.historyLoad;

        final result = await controller.createClosedSession(
          startedAt: start,
          endedAt: end,
        );

        expect(result.status, SleepSessionEditStatus.saved);
        expect(store.inserted.single.startedAt, start);
        expect(store.inserted.single.endedAt, end);
        expect(store.inserted.single.localId, isNotNull);
        expect(
          store.inserted.single.healthClientRecordId,
          'sleepy3-${start.millisecondsSinceEpoch}',
        );

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.closedSessions, hasLength(1));
        expect(state.closedSessions.single.startedAt, start);
        expect(state.closedSessions.single.localId, isNotNull);
        expect(gateway.writes, isEmpty);
      });

      test('rejects a session that overlaps a closed one', () async {
        create();
        await controller.historyLoad;
        await controller.createClosedSession(startedAt: start, endedAt: end);
        store.inserted.clear();

        final result = await controller.createClosedSession(
          startedAt: end.add(const Duration(hours: -1)),
          endedAt: end.add(const Duration(hours: 1)),
        );

        expect(result.status, SleepSessionEditStatus.failed);
        expect(result.error, SessionEditError.overlapsClosedSession);
        expect(store.inserted, isEmpty);
      });

      test('rejects a session that overlaps the open one', () async {
        final open = SleepSession(startedAt: DateTime(2026, 10, 20, 21, 30));
        create(
          initial: SleepSnapshot(openSession: open),
          storeSnapshot: SleepSnapshot(openSession: open),
        );
        await controller.historyLoad;

        final result = await controller.createClosedSession(
          startedAt: DateTime(2026, 10, 20, 21),
          endedAt: DateTime(2026, 10, 20, 22),
        );

        expect(result.status, SleepSessionEditStatus.failed);
        expect(result.error, SessionEditError.overlapsOpenSession);
        expect(store.inserted, isEmpty);
      });

      test('rejects a future end', () async {
        create();
        await controller.historyLoad;

        final result = await controller.createClosedSession(
          startedAt: DateTime(2026, 10, 20, 14),
          endedAt: DateTime(2026, 10, 20, 23),
        );

        expect(result.status, SleepSessionEditStatus.failed);
        expect(result.error, SessionEditError.endInTheFuture);
        expect(store.inserted, isEmpty);
      });

      test('rejects a sleep shorter than ten minutes', () async {
        create();
        await controller.historyLoad;

        final result = await controller.createClosedSession(
          startedAt: DateTime(2026, 10, 20, 6, 55),
          endedAt: DateTime(2026, 10, 20, 7),
        );

        expect(result.status, SleepSessionEditStatus.failed);
        expect(result.error, SessionEditError.tooShort);
      });

      test('uploads the new session in Google Health', () async {
        final sync = FakeHealthSyncStore()
          ..addLocal(
            SleepSession(
              startedAt: start,
              endedAt: end,
              healthClientRecordId: 'sleepy3-${start.millisecondsSinceEpoch}',
            ),
          );
        final healthGateway = FakeHealthConnectGateway();
        create(
          source: SleepDataSource.healthConnect,
          healthGateway: healthGateway,
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final result = await controller.createClosedSession(
          startedAt: start,
          endedAt: end,
        );

        expect(result.status, SleepSessionEditStatus.saved);
        expect(healthGateway.writes.single.startedAt, start);
        expect(healthGateway.writes.single.endedAt, end);
        expect(
          healthGateway.writes.single.clientRecordId,
          'sleepy3-${start.millisecondsSinceEpoch}',
        );
        expect(sync.rows.single.healthSyncedAt, isNotNull);
        expect(container.read(healthSyncControllerProvider).pendingCount, 0);

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.closedSessions, hasLength(1));
        expect(state.closedSessions.single.startedAt, start);
        expect(state.closedSessions.single.endedAt, end);
        expect(state.closedSessions.single.sourceId, isNotNull);
      });

      test('a failed upload keeps the new session pending', () async {
        final local = SleepSession(
          startedAt: start,
          endedAt: end,
          healthClientRecordId: 'sleepy3-${start.millisecondsSinceEpoch}',
        );
        final sync = FakeHealthSyncStore()..addLocal(local);
        final healthGateway = FakeHealthConnectGateway()..writeSucceeds = false;
        create(
          source: SleepDataSource.healthConnect,
          healthGateway: healthGateway,
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final result = await controller.createClosedSession(
          startedAt: start,
          endedAt: end,
        );

        expect(result.status, SleepSessionEditStatus.savedPendingSync);
        expect(healthGateway.writes, hasLength(1));
        expect(sync.rows.single.healthSyncedAt, isNull);
        expect(container.read(healthSyncControllerProvider).pendingCount, 1);

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.closedSessions, isEmpty);
        expect(store.inserted.single.startedAt, start);
      });
    });

    group('closed session editing', () {
      final start = DateTime(2026, 10, 19, 23);
      final end = DateTime(2026, 10, 20, 7);

      SleepSession localSession({
        int localId = 1,
        String? healthRecordId,
        String? healthClientRecordId,
        DateTime? startedAt,
        DateTime? endedAt,
        String? sourceId,
        bool isDownloaded = false,
      }) {
        return SleepSession(
          startedAt: startedAt ?? start,
          endedAt: endedAt ?? end,
          localId: localId,
          healthRecordId: healthRecordId,
          healthClientRecordId: healthClientRecordId,
          sourceId: sourceId,
          isDownloaded: isDownloaded,
        );
      }

      test(
        'edits a local session in place and keeps the history ready',
        () async {
          final other = localSession(
            localId: 2,
            startedAt: DateTime(2026, 10, 18, 23),
            endedAt: DateTime(2026, 10, 19, 7),
          );
          final session = localSession();
          final sync = FakeHealthSyncStore()
            ..addLocal(other, id: 2)
            ..addLocal(session);
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [other, session]),
            healthSyncStore: sync,
          );
          await controller.historyLoad;
          final loadsBefore = store.closedLoads;

          final newStart = DateTime(2026, 10, 17, 23);
          final newEnd = DateTime(2026, 10, 18, 6);
          final result = await controller.updateClosedSession(
            session: session,
            startedAt: newStart,
            endedAt: newEnd,
          );

          expect(result.status, SleepSessionEditStatus.saved);
          expect(result.session?.startedAt, newStart);
          expect(gateway.writes, isEmpty);

          final state = container.read(sleepTrackingControllerProvider);
          expect(state.historyStatus, SleepHistoryStatus.ready);
          expect(state.closedSessions.map((item) => item.localId), [1, 2]);
          expect(state.closedSessions.map((item) => item.startedAt), [
            newStart,
            other.startedAt,
          ]);
          expect(store.closedLoads, loadsBefore);
          expect(
            store.snapshot.closedSessions
                .firstWhere((item) => item.localId == 1)
                .startedAt,
            newStart,
          );
        },
      );

      test('rejects an edit that overlaps another session', () async {
        final other = localSession(
          localId: 2,
          startedAt: DateTime(2026, 10, 18, 23),
          endedAt: DateTime(2026, 10, 19, 7),
        );
        final session = localSession();
        final sync = FakeHealthSyncStore()
          ..addLocal(other, id: 2)
          ..addLocal(session);
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [other, session]),
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final result = await controller.updateClosedSession(
          session: session,
          startedAt: DateTime(2026, 10, 19, 6),
          endedAt: DateTime(2026, 10, 19, 8),
        );

        expect(result.status, SleepSessionEditStatus.failed);
        expect(result.error, SessionEditError.overlapsClosedSession);
        expect(
          container
              .read(sleepTrackingControllerProvider)
              .closedSessions
              .firstWhere((item) => item.localId == 1)
              .startedAt,
          start,
        );
        expect(
          store.snapshot.closedSessions
              .firstWhere((item) => item.localId == 1)
              .startedAt,
          start,
        );
      });

      test('editing a local session that is in Health Connect updates the same record', () async {
        final session = localSession(
          healthRecordId: 'health-record-1',
          healthClientRecordId: 'sleepy3-1',
        );
        final sync = FakeHealthSyncStore()
          ..addLocal(
            session,
            synced: true,
            syncedAt: end,
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
            healthRecordVersion: 1,
          );
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [session]),
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final newStart = start.add(const Duration(minutes: 30));
        final newEnd = end.add(const Duration(minutes: 15));
        final result = await controller.updateClosedSession(
          session: session,
          startedAt: newStart,
          endedAt: newEnd,
        );

        expect(result.status, SleepSessionEditStatus.saved);
        expect(gateway.writes.single.clientRecordId, 'sleepy3-1');
        expect(gateway.writes.single.clientRecordVersion, 2);
        expect(sync.rows.single.healthRecordVersion, 2);
        expect(sync.rows.single.healthSyncedAt, now);
        expect(sync.rows.single.isPendingUpdate, isFalse);

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.closedSessions.single.startedAt, newStart);
        expect(state.closedSessions.single.endedAt, newEnd);
      });

      test('a failed Health Connect update saves the local copy and leaves it pending', () async {
        final session = localSession(
          healthRecordId: 'health-record-1',
          healthClientRecordId: 'sleepy3-1',
        );
        final sync = FakeHealthSyncStore()
          ..addLocal(
            session,
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
          );
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [session]),
          healthSyncStore: sync,
        );
        gateway.writeError = StateError('offline');
        await controller.historyLoad;

        final newStart = start.add(const Duration(minutes: 30));
        final newEnd = end.add(const Duration(minutes: 15));
        final result = await controller.updateClosedSession(
          session: session,
          startedAt: newStart,
          endedAt: newEnd,
        );

        expect(result.status, SleepSessionEditStatus.savedPendingSync);
        expect(result.session?.startedAt, newStart);
        expect(gateway.writes, hasLength(1));
        expect(sync.rows.single.healthSyncedAt, isNull);
        expect(sync.rows.single.healthRecordVersion, 1);
        expect(container.read(healthSyncControllerProvider).pendingCount, 1);

        final state = container.read(sleepTrackingControllerProvider);
        expect(state.closedSessions.single.startedAt, newStart);
        expect(state.historyStatus, SleepHistoryStatus.ready);
      });

      test('a missing write permission still saves the local copy', () async {
        final session = localSession(
          healthRecordId: 'health-record-1',
          healthClientRecordId: 'sleepy3-1',
        );
        final sync = FakeHealthSyncStore()
          ..addLocal(
            session,
            synced: true,
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
            healthRecordVersion: 1,
          );
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [session]),
          healthSyncStore: sync,
          healthGateway: FakeHealthConnectGateway(writePermission: false),
        );
        await controller.historyLoad;

        final newStart = start.add(const Duration(minutes: 30));
        final newEnd = end.add(const Duration(minutes: 15));
        final result = await controller.updateClosedSession(
          session: session,
          startedAt: newStart,
          endedAt: newEnd,
        );

        expect(result.status, SleepSessionEditStatus.permissionNeeded);
        expect(result.session?.startedAt, newStart);
        expect(gateway.writes, isEmpty);
        expect(
          container
              .read(sleepTrackingControllerProvider)
              .closedSessions
              .single
              .startedAt,
          newStart,
        );
      });

      test(
        'deletes a local session from Health Connect and the database',
        () async {
          final session = localSession(
            healthRecordId: 'fake-sleepy3-1',
            healthClientRecordId: 'sleepy3-1',
          );
          final gateway = FakeHealthConnectGateway(
            sessions: [
              HealthSleepSession(
                uuid: 'fake-sleepy3-1',
                startedAt: start,
                endedAt: end,
                sourceId: 'com.sleepy3.app',
              ),
            ],
          );
          final sync = FakeHealthSyncStore()
            ..addLocal(
              session,
              synced: true,
              healthRecordId: 'fake-sleepy3-1',
              healthClientRecordId: 'sleepy3-1',
              healthRecordVersion: 1,
            );
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [session]),
            healthGateway: gateway,
            healthSyncStore: sync,
          );
          await controller.historyLoad;

          final result = await controller.deleteClosedSession(session);

          expect(result.status, SleepSessionEditStatus.deleted);
          expect(gateway.deletes.single.healthRecordId, 'fake-sleepy3-1');
          expect(gateway.sessions, isEmpty);
          expect(store.snapshot.closedSessions, isEmpty);
          expect(
            container.read(sleepTrackingControllerProvider).closedSessions,
            isEmpty,
          );
          expect(container.read(healthSyncControllerProvider).pendingCount, 0);
        },
      );

      test('a failed Health Connect delete keeps the local session', () async {
        final session = localSession(
          healthRecordId: 'health-record-1',
          healthClientRecordId: 'sleepy3-1',
        );
        final gateway = FakeHealthConnectGateway()..deleteSucceeds = false;
        final sync = FakeHealthSyncStore()
          ..addLocal(
            session,
            synced: true,
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
            healthRecordVersion: 1,
          );
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [session]),
          healthGateway: gateway,
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final result = await controller.deleteClosedSession(session);

        expect(result.status, SleepSessionEditStatus.failed);
        expect(store.snapshot.closedSessions, [session]);
        expect(container.read(sleepTrackingControllerProvider).closedSessions, [
          session,
        ]);
      });

      test(
        'deletes a local session that was never in Health Connect',
        () async {
          // The v4 migration backfills a stable client id on every local row;
          // only a stored Health Connect UUID means a record exists there.
          final session = localSession(healthClientRecordId: 'sleepy3-1');
          final sync = FakeHealthSyncStore()
            ..addLocal(session, healthClientRecordId: 'sleepy3-1');
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [session]),
            healthSyncStore: sync,
          );
          await controller.historyLoad;

          final result = await controller.deleteClosedSession(session);

          expect(result.status, SleepSessionEditStatus.deleted);
          expect(gateway.deletes, isEmpty);
          expect(store.snapshot.closedSessions, isEmpty);
          expect(
            container.read(sleepTrackingControllerProvider).closedSessions,
            isEmpty,
          );
        },
      );

      test(
        'Google Health edits an own record through its local copy',
        () async {
          final localCopy = localSession(
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
            sourceId: 'com.sleepy3.app',
          );
          final gateway = FakeHealthConnectGateway(
            sessions: [
              HealthSleepSession(
                uuid: 'health-record-1',
                startedAt: start,
                endedAt: end,
                sourceId: 'com.sleepy3.app',
              ),
            ],
          );
          gateway.writeTokens['health-record-1'] = const HealthRecordWriteToken(
            clientRecordId: 'sleepy3-1',
            clientRecordVersion: 1,
          );
          final sync = FakeHealthSyncStore()
            ..addLocal(
              localCopy,
              synced: true,
              syncedAt: end,
              healthRecordId: 'health-record-1',
              healthClientRecordId: 'sleepy3-1',
              healthRecordVersion: 1,
            );
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [localCopy]),
            source: SleepDataSource.healthConnect,
            healthGateway: gateway,
            healthSyncStore: sync,
          );
          await controller.historyLoad;

          final newStart = start.add(const Duration(minutes: 30));
          final newEnd = end.add(const Duration(minutes: 15));
          final result = await controller.updateClosedSession(
            session: localCopy,
            startedAt: newStart,
            endedAt: newEnd,
          );

          expect(result.status, SleepSessionEditStatus.saved);
          expect(gateway.writes.single.clientRecordId, 'sleepy3-1');
          expect(gateway.writes.single.clientRecordVersion, 2);
          expect(sync.rows.single.healthRecordVersion, 2);
          expect(sync.rows.single.healthSyncedAt, now);
          expect(store.snapshot.closedSessions.single.startedAt, newStart);

          final state = container.read(sleepTrackingControllerProvider);
          expect(state.closedSessions.single.startedAt, newStart);
          expect(state.closedSessions.single.healthRecordId, 'health-record-1');
          expect(state.historyStatus, SleepHistoryStatus.ready);
        },
      );

      test(
        'Google Health keeps the editor open when the record write fails',
        () async {
          final localCopy = localSession(
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
            sourceId: 'com.sleepy3.app',
          );
          final gateway = FakeHealthConnectGateway(
            sessions: [
              HealthSleepSession(
                uuid: 'health-record-1',
                startedAt: start,
                endedAt: end,
                sourceId: 'com.sleepy3.app',
              ),
            ],
          )..writeError = StateError('offline');
          final sync = FakeHealthSyncStore()
            ..addLocal(
              localCopy,
              synced: true,
              healthRecordId: 'health-record-1',
              healthClientRecordId: 'sleepy3-1',
              healthRecordVersion: 1,
            );
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [localCopy]),
            source: SleepDataSource.healthConnect,
            healthGateway: gateway,
            healthSyncStore: sync,
          );
          await controller.historyLoad;

          final newStart = start.add(const Duration(minutes: 30));
          final newEnd = end.add(const Duration(minutes: 15));
          final result = await controller.updateClosedSession(
            session: localCopy,
            startedAt: newStart,
            endedAt: newEnd,
          );

          expect(result.status, SleepSessionEditStatus.failed);
          expect(store.snapshot.closedSessions.single.startedAt, start);
          expect(
            container
                .read(sleepTrackingControllerProvider)
                .closedSessions
                .single
                .startedAt,
            start,
          );
        },
      );

      test('Google Health keeps other apps read-only', () async {
        final session = SleepSession(
          startedAt: start,
          endedAt: end,
          healthRecordId: 'other-record',
          sourceId: 'com.example.other',
        );
        final gateway = FakeHealthConnectGateway(
          sessions: [
            HealthSleepSession(
              uuid: 'other-record',
              startedAt: start,
              endedAt: end,
              sourceId: 'com.example.other',
            ),
          ],
        );
        create(source: SleepDataSource.healthConnect, healthGateway: gateway);
        await controller.historyLoad;

        final update = await controller.updateClosedSession(
          session: session,
          startedAt: start.add(const Duration(minutes: 30)),
          endedAt: end.add(const Duration(minutes: 30)),
        );
        final delete = await controller.deleteClosedSession(session);

        expect(update.status, SleepSessionEditStatus.failed);
        expect(delete.status, SleepSessionEditStatus.failed);
        expect(gateway.writes, isEmpty);
        expect(gateway.deletes, isEmpty);
        expect(
          container.read(sleepTrackingControllerProvider).closedSessions,
          hasLength(1),
        );
      });

      test(
        'Google Health updates and deletes an own record without a local copy',
        () async {
          final session = SleepSession(
            startedAt: start,
            endedAt: end,
            healthRecordId: 'health-record-1',
            sourceId: 'com.sleepy3.app',
          );
          final gateway = FakeHealthConnectGateway(
            sessions: [
              HealthSleepSession(
                uuid: 'health-record-1',
                startedAt: start,
                endedAt: end,
                sourceId: 'com.sleepy3.app',
              ),
            ],
          );
          create(source: SleepDataSource.healthConnect, healthGateway: gateway);
          await controller.historyLoad;

          final newStart = start.add(const Duration(minutes: 30));
          final newEnd = end.add(const Duration(minutes: 30));
          final update = await controller.updateClosedSession(
            session: session,
            startedAt: newStart,
            endedAt: newEnd,
          );

          expect(update.status, SleepSessionEditStatus.saved);
          expect(gateway.writes, isEmpty);
          expect(gateway.updates, hasLength(1));
          expect(gateway.updates.single.healthRecordId, 'health-record-1');
          expect(gateway.sessions.single.startedAt, newStart);
          expect(
            container
                .read(sleepTrackingControllerProvider)
                .closedSessions
                .single
                .startedAt,
            newStart,
          );

          final delete = await controller.deleteClosedSession(session);

          expect(delete.status, SleepSessionEditStatus.deleted);
          expect(gateway.deletes.single.healthRecordId, 'health-record-1');
          expect(gateway.sessions, isEmpty);
          expect(
            container.read(sleepTrackingControllerProvider).closedSessions,
            isEmpty,
          );
        },
      );

      test(
        'Google Health deletes the local copy after Health Connect',
        () async {
          final localCopy = localSession(
            healthRecordId: 'fake-sleepy3-1',
            healthClientRecordId: 'sleepy3-1',
            sourceId: 'com.sleepy3.app',
          );
          final gateway = FakeHealthConnectGateway(
            sessions: [
              HealthSleepSession(
                uuid: 'fake-sleepy3-1',
                startedAt: start,
                endedAt: end,
                sourceId: 'com.sleepy3.app',
              ),
            ],
          );
          final sync = FakeHealthSyncStore()
            ..addLocal(
              localCopy,
              synced: true,
              healthRecordId: 'fake-sleepy3-1',
              healthClientRecordId: 'sleepy3-1',
              healthRecordVersion: 1,
            );
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [localCopy]),
            source: SleepDataSource.healthConnect,
            healthGateway: gateway,
            healthSyncStore: sync,
          );
          await controller.historyLoad;

          final result = await controller.deleteClosedSession(localCopy);

          expect(result.status, SleepSessionEditStatus.deleted);
          expect(gateway.deletes.single.healthRecordId, 'fake-sleepy3-1');
          expect(store.snapshot.closedSessions, isEmpty);
          expect(
            container.read(sleepTrackingControllerProvider).closedSessions,
            isEmpty,
          );
        },
      );

      test(
        'falls back to the current record when both stored ids are stale',
        () async {
          final session = localSession(
            healthRecordId: 'stale-uuid',
            healthClientRecordId: 'stale-client',
          );
          final gateway = FakeHealthConnectGateway(
            sessions: [
              HealthSleepSession(
                uuid: 'current-uuid',
                startedAt: start,
                endedAt: end,
                sourceId: 'com.sleepy3.app',
              ),
            ],
          );
          final sync = FakeHealthSyncStore()
            ..addLocal(
              session,
              synced: true,
              healthRecordId: 'stale-uuid',
              healthClientRecordId: 'stale-client',
              healthRecordVersion: 1,
            );
          create(
            storeSnapshot: SleepSnapshot(closedSessions: [session]),
            healthGateway: gateway,
            healthSyncStore: sync,
          );
          await controller.historyLoad;

          final result = await controller.deleteClosedSession(session);

          expect(result.status, SleepSessionEditStatus.deleted);
          expect(gateway.sessions, isEmpty);
          expect(gateway.deletes.map((delete) => delete.healthRecordId), [
            'stale-uuid',
            null,
            'current-uuid',
          ]);
          expect(store.snapshot.closedSessions, isEmpty);
        },
      );

      test('deletes a local row whose Health Connect record is gone', () async {
        final session = localSession(
          healthRecordId: 'gone-uuid',
          healthClientRecordId: 'sleepy3-1',
        );
        final gateway = FakeHealthConnectGateway();
        final sync = FakeHealthSyncStore()
          ..addLocal(
            session,
            synced: true,
            healthRecordId: 'gone-uuid',
            healthClientRecordId: 'sleepy3-1',
            healthRecordVersion: 1,
          );
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [session]),
          healthGateway: gateway,
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final result = await controller.deleteClosedSession(session);

        expect(result.status, SleepSessionEditStatus.deleted);
        expect(gateway.sessions, isEmpty);
        expect(store.snapshot.closedSessions, isEmpty);
      });

      test('keeps the new Health Connect identity after an edit', () async {
        final localCopy = localSession(
          healthRecordId: 'health-record-1',
          healthClientRecordId: 'sleepy3-1',
          sourceId: 'com.sleepy3.app',
        );
        final gateway = FakeHealthConnectGateway(
          sessions: [
            HealthSleepSession(
              uuid: 'health-record-1',
              startedAt: start,
              endedAt: end,
              sourceId: 'com.sleepy3.app',
            ),
          ],
        )..updateChangesUuid = true;
        gateway.writeTokens['health-record-1'] = const HealthRecordWriteToken(
          clientRecordId: 'sleepy3-1',
          clientRecordVersion: 1,
        );
        final sync = FakeHealthSyncStore()
          ..addLocal(
            localCopy,
            synced: true,
            healthRecordId: 'health-record-1',
            healthClientRecordId: 'sleepy3-1',
            healthRecordVersion: 1,
          );
        create(
          storeSnapshot: SleepSnapshot(closedSessions: [localCopy]),
          source: SleepDataSource.healthConnect,
          healthGateway: gateway,
          healthSyncStore: sync,
        );
        await controller.historyLoad;

        final result = await controller.updateClosedSession(
          session: localCopy,
          startedAt: start.add(const Duration(minutes: 30)),
          endedAt: end.add(const Duration(minutes: 30)),
        );

        expect(result.status, SleepSessionEditStatus.saved);
        expect(result.session?.healthRecordId, 'updated-health-record-1');
        expect(
          container
              .read(sleepTrackingControllerProvider)
              .closedSessions
              .single
              .healthRecordId,
          'updated-health-record-1',
        );
        expect(sync.rows.single.healthRecordId, 'updated-health-record-1');
      });
    });

    test(
      'refreshHistory keeps the rows visible while the source is read',
      () async {
        final old = closed(
          DateTime(2026, 10, 19, 23),
          DateTime(2026, 10, 20, 7),
        );
        final fresh = closed(
          DateTime(2026, 10, 20, 22),
          DateTime(2026, 10, 21, 6),
        );
        create(storeSnapshot: SleepSnapshot(closedSessions: [old]));
        await controller.historyLoad;

        store.snapshot = SleepSnapshot(closedSessions: [fresh]);
        store.closedLoadGate = Completer<void>();
        final refresh = controller.refreshHistory();
        await Future<void>.delayed(Duration.zero);

        var state = container.read(sleepTrackingControllerProvider);
        expect(state.historyStatus, SleepHistoryStatus.ready);
        expect(state.closedSessions, [old]);

        store.closedLoadGate!.complete();
        expect(await refresh, isTrue);

        state = container.read(sleepTrackingControllerProvider);
        expect(state.historyStatus, SleepHistoryStatus.ready);
        expect(state.closedSessions, [fresh]);
      },
    );

    test('refreshHistory keeps the visible rows when the read fails', () async {
      final old = closed(DateTime(2026, 10, 19, 23), DateTime(2026, 10, 20, 7));
      create(storeSnapshot: SleepSnapshot(closedSessions: [old]));
      await controller.historyLoad;

      store.closedLoadError = StateError('offline');
      final refreshed = await controller.refreshHistory();

      final state = container.read(sleepTrackingControllerProvider);
      expect(refreshed, isFalse);
      expect(state.historyStatus, SleepHistoryStatus.ready);
      expect(state.closedSessions, [old]);
      expect(state.historyError, isNull);
    });
  });
}
