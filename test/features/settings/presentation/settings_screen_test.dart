import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sleepy3/core/theme/sleepy3_theme.dart';
import 'package:sleepy3/features/backup/application/backup_providers.dart';
import 'package:sleepy3/features/backup/domain/sleep_history_file.dart';
import 'package:sleepy3/features/health/application/health_connect_gateway_provider.dart';
import 'package:sleepy3/features/health/application/health_sync_controller.dart';
import 'package:sleepy3/features/health/application/health_sync_store_provider.dart';
import 'package:sleepy3/features/health/application/sleep_data_source_controller.dart';
import 'package:sleepy3/features/health/domain/health_connect_gateway.dart';
import 'package:sleepy3/features/health/domain/health_sleep_session.dart';
import 'package:sleepy3/features/health/domain/sleep_data_source.dart';
import 'package:sleepy3/features/reminders/application/sleep_reminder_controller.dart';
import 'package:sleepy3/features/reminders/domain/sleep_reminder.dart';
import 'package:sleepy3/features/settings/application/app_version_provider.dart';
import 'package:sleepy3/features/settings/application/language_controller.dart';
import 'package:sleepy3/features/settings/application/sleep_goal_controller.dart';
import 'package:sleepy3/features/settings/domain/app_language.dart';
import 'package:sleepy3/features/settings/domain/app_theme_mode.dart';
import 'package:sleepy3/features/settings/domain/app_time_format.dart';
import 'package:sleepy3/features/settings/domain/app_version.dart';
import 'package:sleepy3/features/settings/domain/sleep_start_delay.dart';
import 'package:sleepy3/features/settings/presentation/settings_screen.dart';
import 'package:sleepy3/features/settings/presentation/widgets/bento/bento_badge.dart';
import 'package:sleepy3/features/settings/presentation/widgets/bento/bento_figure.dart';
import 'package:sleepy3/features/sleep_tracking/application/sleep_tracking_controller.dart';
import 'package:sleepy3/features/sleep_tracking/application/sleep_tracking_providers.dart';
import 'package:sleepy3/features/sleep_tracking/application/sleeping_notification_controller.dart';
import 'package:sleepy3/features/sleep_tracking/application/sleeping_notification_enabled_controller.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_goal.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_session.dart';
import 'package:sleepy3/features/sleep_tracking/domain/sleep_session_store.dart';
import 'package:sleepy3/features/stats/application/stats_summary_controller.dart';
import 'package:sleepy3/features/stats/domain/stats_summary_option.dart';
import 'package:sleepy3/features/stats/presentation/stats_summary_picker.dart';
import 'package:sleepy3/features/updates/application/update_providers.dart';
import 'package:sleepy3/l10n/l10n.dart';

import '../../backup/fakes.dart';
import '../../health/fakes.dart';
import '../../reminders/fakes.dart';
import '../../updates/fakes.dart';
import '../fakes.dart';
import '../../sleep_tracking/fakes.dart';

void main() {
  setUpAll(() async {
    // Render with the bundled font so the 360dp/200% checks use production
    // metrics instead of the test font's square glyphs.
    final loader = FontLoader('SpaceGrotesk');
    loader.addFont(
      rootBundle.load('assets/fonts/SpaceGrotesk-VariableFont.ttf'),
    );
    await loader.load();
  });

  Future<FakeSettingsStore> pumpSettings(
    WidgetTester tester, {
    AppThemeMode initial = AppThemeMode.system,
    AppTimeFormat initialTimeFormat = AppTimeFormat.twelveHour,
    AppLanguage initialLanguage = AppLanguage.english,
    SleepDataSource source = SleepDataSource.local,
    SleepReminder initialReminder = SleepReminder.defaults,
    AppVersion? version,
    FakeSettingsStore? store,
    FakeHealthConnectGateway? gateway,
    FakeHealthSyncStore? healthSyncStore,
    FakeSleepReminderScheduler? reminderScheduler,
    bool sleepingNotificationEnabled = true,
    FakeSleepingNotificationPresenter? sleepingNotificationPresenter,
    FakeSleepHistoryFileGateway? historyFileGateway,
    FakeSleepSessionStore? sleepStore,
    FakeAppReleaseGateway? releaseGateway,
    FakeUpdateLinkLauncher? updateLinkLauncher,
    Duration initialSleepGoal = defaultSleepGoal,
    double textScale = 1,
    Size size = const Size(360, 800),
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final settingsStore = store ?? FakeSettingsStore(sleepDataSource: source);
    final data = Sleepy3Theme.light();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(settingsStore),
          initialThemeModeProvider.overrideWithValue(initial),
          initialTimeFormatProvider.overrideWithValue(initialTimeFormat),
          initialLanguageProvider.overrideWithValue(initialLanguage),
          initialSleepGoalProvider.overrideWithValue(initialSleepGoal),
          initialSleepDataSourceProvider.overrideWithValue(source),
          initialSleepReminderProvider.overrideWithValue(initialReminder),
          sleepReminderSchedulerProvider.overrideWithValue(
            reminderScheduler ?? FakeSleepReminderScheduler(),
          ),
          initialSleepingNotificationEnabledProvider.overrideWithValue(
            sleepingNotificationEnabled,
          ),
          sleepingNotificationPresenterProvider.overrideWithValue(
            sleepingNotificationPresenter ??
                FakeSleepingNotificationPresenter(),
          ),
          healthConnectGatewayProvider.overrideWithValue(
            gateway ?? FakeHealthConnectGateway(),
          ),
          healthSyncStoreProvider.overrideWithValue(
            healthSyncStore ?? FakeHealthSyncStore(),
          ),
          sleepSessionStoreProvider.overrideWithValue(
            sleepStore ?? FakeSleepSessionStore(),
          ),
          sleepHistoryFileGatewayProvider.overrideWithValue(
            historyFileGateway ?? FakeSleepHistoryFileGateway(),
          ),
          appReleaseGatewayProvider.overrideWithValue(
            releaseGateway ?? FakeAppReleaseGateway(testRelease('0.1.0')),
          ),
          updateLinkLauncherProvider.overrideWithValue(
            updateLinkLauncher ?? FakeUpdateLinkLauncher(),
          ),
          sleepClockProvider.overrideWithValue(
            () => DateTime(2026, 10, 21, 6, 20),
          ),
          appVersionProvider.overrideWithValue(version),
        ],
        child: Consumer(
          builder: (context, ref, child) {
            final language = ref.watch(languageControllerProvider);
            return M3EMaterialApp(
              title: 'Sleepy3',
              data: data,
              theme: data.toThemeData(),
              locale: language.locale,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: SettingsScreen()),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The app refreshes the connection on launch and resume, after the splash;
    // this standalone screen gets that same refresh.
    await ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)))
        .read(healthSyncControllerProvider.notifier)
        .refresh();
    await tester.pumpAndSettle();
    return settingsStore;
  }

  // Labels sit inside the row's tappable surface, so the label itself is not
  // the hit target. Tapping its center still activates the row.
  Future<void> tapLabel(WidgetTester tester, String label) async {
    final finder = find.text(label);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        160,
        scrollable: find.byType(Scrollable).first,
      );
    } else {
      await tester.ensureVisible(finder.first);
    }
    await tester.pumpAndSettle();
    await tester.tap(finder, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  Future<void> tapPickerLabel(WidgetTester tester, String label) async {
    final finder = find.text(label);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        240,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('stats-summary-picker-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    } else {
      await tester.ensureVisible(finder.first);
    }
    await tester.pumpAndSettle();
    await tester.tap(finder.first, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  Future<void> scrollToLabel(
    WidgetTester tester,
    String label, {
    double delta = 160,
  }) async {
    final finder = find.text(label);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        delta,
        scrollable: find.byType(Scrollable).first,
      );
    } else {
      await tester.ensureVisible(finder.first);
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapDialogLabel(WidgetTester tester, String label) async {
    final finder = find.descendant(
      of: find.byType(M3EDialog),
      matching: find.text(label),
    );
    await tester.tap(finder.last, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  Future<void> openSleepDataPage(WidgetTester tester) async {
    if (find.byKey(const ValueKey('sleep-data-page')).evaluate().isNotEmpty) {
      return;
    }
    await tapLabel(tester, 'Sleep data');
    await tester.pumpAndSettle();
  }

  Future<void> openAppearancePage(WidgetTester tester) async {
    if (find.byKey(const ValueKey('appearance-page')).evaluate().isNotEmpty) {
      return;
    }
    await tapLabel(tester, 'Appearance');
    await tester.pumpAndSettle();
  }

  Future<void> backFromPage(WidgetTester tester) async {
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pop();
    await tester.pumpAndSettle();
  }

  Future<void> chooseSource(WidgetTester tester, String label) async {
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Source');
    await tapDialogLabel(tester, label);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
  }

  testWidgets('sleep data offers an opt-in start delay below the source', (
    tester,
  ) async {
    final store = await pumpSettings(tester, textScale: 2);
    await openSleepDataPage(tester);

    const label = 'Time to fall asleep';
    expect(find.text('No delay'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(label)).dy,
      greaterThan(tester.getTopLeft(find.text('Source')).dy),
    );
    await tapLabel(tester, label);
    await tapDialogLabel(tester, '10 minutes');
    await tapDialogLabel(tester, 'Apply');
    expect(store.sleepStartDelay, SleepStartDelay.ten);
    expect(find.text('10 minutes'), findsOneWidget);

    await tapLabel(tester, label);
    await tapDialogLabel(tester, 'No delay');
    await tapDialogLabel(tester, 'Apply');
    expect(store.sleepStartDelay, SleepStartDelay.none);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the settings bento', (tester) async {
    await pumpSettings(
      tester,
      version: const AppVersion(version: '0.1.0', buildNumber: '1'),
    );

    expect(find.text('Settings'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Settings'));
    expect(title.style?.fontFamily, Sleepy3Theme.brandFontFamily);
    expect(title.style?.fontVariations!.single.value, 28);
    expect(find.text('Sleep goal'), findsOneWidget);
    expect(find.text('8h'), findsOneWidget);
    expect(find.text('a night'), findsOneWidget);
    expect(find.text('Sleep reminder'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Sleep in progress'), findsOneWidget);

    await scrollToLabel(tester, 'Sleep data');
    expect(find.text('Sleep data'), findsOneWidget);

    await scrollToLabel(tester, 'Appearance');
    expect(find.text('Appearance'), findsOneWidget);

    await scrollToLabel(tester, 'Stats summary');
    expect(find.text('Stats summary'), findsOneWidget);
    expect(find.text('Sleep duration'), findsOneWidget);

    await scrollToLabel(tester, 'Sleepy3');
    expect(find.text('Sleepy3'), findsOneWidget);
    expect(find.text('Version 0.1.0'), findsOneWidget);
    expect(find.text('0.1.0 (1)'), findsNothing);
    expect(find.text('On-device only.'), findsOneWidget);

    await scrollToLabel(tester, 'Licenses');
    expect(find.text('Licenses'), findsOneWidget);
  });

  testWidgets('each settings card uses a different M3 figure', (tester) async {
    await pumpSettings(tester);

    const expected = <(String, BentoFigureShape)>[
      ('settings-goal-card', BentoFigureShape.arch),
      ('settings-reminder-card', BentoFigureShape.softBurst),
      ('settings-sleep-status-card', BentoFigureShape.puffy),
      ('settings-data-card', BentoFigureShape.clamShell),
      ('settings-appearance-card', BentoFigureShape.cookie7Sided),
      ('settings-stats-card', BentoFigureShape.puffyDiamond),
      ('settings-about-card', BentoFigureShape.clover4Leaf),
    ];
    expect(expected.map((entry) => entry.$2).toSet(), hasLength(7));
    const raisedCards = {'settings-goal-card', 'settings-data-card'};

    for (final (key, shape) in expected) {
      final card = find.byKey(ValueKey(key));
      if (card.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          card,
          160,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(card.first);
      await tester.pumpAndSettle();
      final figure = tester.widget<BentoFigure>(
        find.descendant(of: card, matching: find.byType(BentoFigure)),
      );
      expect(figure.shape, shape, reason: '$key figure');
      expect(
        figure.placement,
        raisedCards.contains(key)
            ? BentoFigurePlacement.wideRaised
            : key == 'settings-about-card'
            ? BentoFigurePlacement.wide
            : BentoFigurePlacement.half,
        reason: '$key placement',
      );

      final badge = find.descendant(
        of: card,
        matching: find.byType(BentoBadge),
      );
      if (badge.evaluate().isEmpty) {
        expect(key, 'settings-about-card');
      } else {
        expect(
          tester.widget<BentoBadge>(badge).shape,
          shape,
          reason: '$key badge',
        );
      }
    }
  });

  testWidgets('the whole sleep status card toggles', (tester) async {
    final store = await pumpSettings(tester);

    final card = find.byKey(const ValueKey('settings-sleep-status-card'));
    await tester.scrollUntilVisible(
      card,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(card.first);
    await tester.pumpAndSettle();

    final rect = tester.getRect(card);
    await tester.tapAt(rect.bottomLeft + const Offset(20, -16));
    await tester.pumpAndSettle();

    expect(store.sleepingNotificationEnabledSaves, [false]);
  });

  testWidgets('the reminder card padding toggles', (tester) async {
    final store = await pumpSettings(tester);

    final card = find.byKey(const ValueKey('settings-reminder-card'));
    await tester.scrollUntilVisible(
      card,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(card.first);
    await tester.pumpAndSettle();

    final rect = tester.getRect(card);
    await tester.tapAt(Offset(rect.left + 7, rect.center.dy));
    await tester.pumpAndSettle();

    expect(store.reminderSaves.single.enabled, isTrue);
  });

  testWidgets('announces the sleep reminder as a switch', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpSettings(tester);

      final node = tester.getSemantics(find.bySemanticsLabel('Sleep reminder'));
      final data = node.getSemanticsData();

      expect(data.flagsCollection.isToggled, Tristate.isFalse);
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
    'enabling the sleep reminder requests permission and schedules it',
    (tester) async {
      final scheduler = FakeSleepReminderScheduler();
      final store = await pumpSettings(tester, reminderScheduler: scheduler);

      await tapLabel(tester, 'Sleep reminder');

      expect(scheduler.permissionRequests, 1);
      expect(scheduler.scheduled, hasLength(1));
      expect(
        scheduler.scheduled.single.reminder,
        const SleepReminder(enabled: true, hour: 22, minute: 0),
      );
      expect(store.reminderSaves.single.enabled, isTrue);
      expect(
        tester
            .widget<M3ESwitch>(
              find.byKey(const ValueKey('sleep-reminder-switch')),
            )
            .value,
        isTrue,
      );
      expect(find.text('Every day'), findsOneWidget);
      expect(find.text('10:00 PM'), findsOneWidget);
    },
  );

  testWidgets('denied notification permission keeps the reminder off', (
    tester,
  ) async {
    final scheduler = FakeSleepReminderScheduler(permissionGranted: false);
    final store = await pumpSettings(tester, reminderScheduler: scheduler);

    await tapLabel(tester, 'Sleep reminder');

    expect(
      tester
          .widget<M3ESwitch>(
            find.byKey(const ValueKey('sleep-reminder-switch')),
          )
          .value,
      isFalse,
    );
    expect(scheduler.scheduled, isEmpty);
    expect(store.reminderSaves, isEmpty);
    expect(
      find.text('Allow notifications to get the sleep reminder.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    expect(scheduler.openSettingsCalls, 1);
  });

  testWidgets('shows the Sleep in progress notification on by default', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpSettings(tester);
      await scrollToLabel(tester, 'Sleep in progress');

      final node = tester.getSemantics(
        find.bySemanticsLabel('Sleep in progress'),
      );

      expect(
        node.getSemanticsData().flagsCollection.isToggled,
        Tristate.isTrue,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
    'disabling the Sleep in progress notification saves and cancels',
    (tester) async {
      final presenter = FakeSleepingNotificationPresenter();
      final store = await pumpSettings(
        tester,
        sleepingNotificationPresenter: presenter,
      );

      await tapLabel(tester, 'Sleep in progress');

      expect(store.sleepingNotificationEnabledSaves, [false]);
      expect(
        tester
            .widget<M3ESwitch>(
              find.byKey(const ValueKey('sleep-status-switch')),
            )
            .value,
        isFalse,
      );
      expect(presenter.cancels, 1);
    },
  );

  testWidgets(
    'enabling the Sleep in progress notification asks for permission',
    (tester) async {
      final presenter = FakeSleepingNotificationPresenter(
        notificationsAreEnabled: false,
        permissionGranted: true,
      );
      final store = await pumpSettings(
        tester,
        sleepingNotificationEnabled: false,
        sleepingNotificationPresenter: presenter,
      );

      await tapLabel(tester, 'Sleep in progress');

      expect(presenter.permissionRequests, 1);
      expect(store.sleepingNotificationEnabledSaves, [true]);
      expect(
        tester
            .widget<M3ESwitch>(
              find.byKey(const ValueKey('sleep-status-switch')),
            )
            .value,
        isTrue,
      );
    },
  );

  testWidgets(
    'a denied permission keeps the Sleep in progress notification off',
    (tester) async {
      final presenter = FakeSleepingNotificationPresenter(
        notificationsAreEnabled: false,
        permissionGranted: false,
      );
      final store = await pumpSettings(
        tester,
        sleepingNotificationEnabled: false,
        sleepingNotificationPresenter: presenter,
      );

      await tapLabel(tester, 'Sleep in progress');

      expect(
        tester
            .widget<M3ESwitch>(
              find.byKey(const ValueKey('sleep-status-switch')),
            )
            .value,
        isFalse,
      );
      expect(store.sleepingNotificationEnabledSaves, isEmpty);
      expect(store.sleepNotificationPermissionAskedSaves, [true]);
      expect(
        find.text('Allow notifications to show your sleep status.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();

      expect(presenter.openSettingsCalls, 1);
    },
  );

  testWidgets('shows a warning when Android blocks notifications', (
    tester,
  ) async {
    final scheduler = FakeSleepReminderScheduler(
      notificationsAreEnabled: false,
    );
    await pumpSettings(
      tester,
      initialReminder: const SleepReminder(enabled: true, hour: 22, minute: 0),
      reminderScheduler: scheduler,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    await container
        .read(sleepReminderControllerProvider.notifier)
        .sync(isSleeping: false);
    await tester.pumpAndSettle();

    expect(find.text('Notifications are off'), findsOneWidget);
    expect(
      find.text('Allow Sleepy3 to send the notification.'),
      findsOneWidget,
    );
  });

  testWidgets('reminder details fit at 200% text in Spanish', (tester) async {
    final scheduler = FakeSleepReminderScheduler(
      notificationsAreEnabled: false,
    );
    await pumpSettings(
      tester,
      initialLanguage: AppLanguage.spanish,
      initialReminder: const SleepReminder(enabled: true, hour: 22, minute: 0),
      reminderScheduler: scheduler,
      textScale: 2,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    await container
        .read(sleepReminderControllerProvider.notifier)
        .sync(isSleeping: false);
    await tester.pumpAndSettle();
    await scrollToLabel(tester, 'Aviso de sueño');

    expect(tester.takeException(), isNull);
    for (final finder in [
      find.text('Aviso de sueño'),
      find.textContaining('Todos los días'),
      find.textContaining('10:00'),
      find.text('Las notificaciones están desactivadas'),
      find.text('Permite que Sleepy3 envíe la notificación.'),
    ]) {
      final paragraph = tester.renderObject<RenderParagraph>(finder.first);
      expect(paragraph.didExceedMaxLines, isFalse, reason: finder.toString());
    }
  });

  testWidgets('the reminder time chip opens the time picker', (tester) async {
    final store = await pumpSettings(
      tester,
      initialReminder: const SleepReminder(enabled: true, hour: 22, minute: 0),
    );

    await tester.tap(find.byKey(const ValueKey('sleep-reminder-time')));
    await tester.pumpAndSettle();

    expect(find.text('OK'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(store.reminderSaves, isEmpty);
    expect(
      tester
          .widget<M3ESwitch>(
            find.byKey(const ValueKey('sleep-reminder-switch')),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('opens the source dialog with Local and Google Health', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openSleepDataPage(tester);

    await tapLabel(tester, 'Source');

    expect(find.text('Sleep data source'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    expect(find.text('Local'), findsNWidgets(2));
    expect(find.text('Google Health'), findsNWidgets(2));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Sleep data source'), findsNothing);
    expect(find.text('Local'), findsOneWidget);
  });

  testWidgets('switching to Google Health requests permissions and saves', (
    tester,
  ) async {
    final gateway = FakeHealthConnectGateway(
      readPermission: false,
      writePermission: false,
      grantReadOnRequest: true,
      grantWriteOnRequest: true,
    );
    final store = await pumpSettings(tester, gateway: gateway);

    await chooseSource(tester, 'Google Health');

    expect(gateway.permissionRequestCalls, 1);
    expect(store.sourceSaves, [SleepDataSource.healthConnect]);
    expect(
      find.descendant(
        of: find.byType(M3EListItem),
        matching: find.text('Google Health'),
      ),
      findsOneWidget,
    );

    await scrollToLabel(tester, 'Connected');
    expect(find.text('Connected'), findsOneWidget);

    await backFromPage(tester);
    await scrollToLabel(
      tester,
      'Stored in Health Connect. Google Health can read it.',
    );
    expect(
      find.text('Stored in Health Connect. Google Health can read it.'),
      findsOneWidget,
    );
  });

  testWidgets('a denied permission keeps Local and explains why', (
    tester,
  ) async {
    final gateway = FakeHealthConnectGateway(
      readPermission: false,
      writePermission: false,
      grantReadOnRequest: false,
      grantWriteOnRequest: false,
    );
    final store = await pumpSettings(tester, gateway: gateway);

    await chooseSource(tester, 'Google Health');

    expect(store.sourceSaves, isEmpty);
    expect(find.text('Local'), findsOneWidget);
    expect(
      find.text('Google Health needs permission to read and write sleep.'),
      findsOneWidget,
    );
    await backFromPage(tester);
    await scrollToLabel(tester, 'On-device only.');
    expect(find.text('On-device only.'), findsOneWidget);
  });

  testWidgets('reports an unavailable Health Connect', (tester) async {
    final store = await pumpSettings(
      tester,
      gateway: FakeHealthConnectGateway(
        availability: HealthConnectAvailability.unavailable,
      ),
    );

    await chooseSource(tester, 'Google Health');

    expect(store.sourceSaves, isEmpty);
    expect(find.text('Local'), findsOneWidget);
    expect(
      find.text('Google Health is not available on this device.'),
      findsOneWidget,
    );
  });

  testWidgets('reports a Health Connect update that is required', (
    tester,
  ) async {
    final store = await pumpSettings(
      tester,
      gateway: FakeHealthConnectGateway(
        availability: HealthConnectAvailability.updateRequired,
      ),
    );

    await chooseSource(tester, 'Google Health');

    expect(store.sourceSaves, isEmpty);
    expect(find.text('Local'), findsOneWidget);
    expect(
      find.text('Update Health Connect to use Google Health.'),
      findsOneWidget,
    );
  });

  testWidgets('a failed save keeps the previous source', (tester) async {
    final store = FakeSettingsStore(failWrites: true);
    await pumpSettings(tester, store: store);

    await chooseSource(tester, 'Google Health');

    expect(store.sourceSaves, isEmpty);
    expect(find.text('Local'), findsOneWidget);
    expect(find.text("Couldn't save the sleep data source."), findsOneWidget);
  });

  testWidgets('switching back to Local does not revoke permissions', (
    tester,
  ) async {
    final gateway = FakeHealthConnectGateway(
      readPermission: true,
      writePermission: true,
    );
    final store = await pumpSettings(
      tester,
      source: SleepDataSource.healthConnect,
      gateway: gateway,
    );

    await openSleepDataPage(tester);
    await chooseSource(tester, 'Local');

    expect(store.sourceSaves, [SleepDataSource.local]);
    expect(gateway.readPermission, isTrue);
    expect(gateway.writePermission, isTrue);
    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Google Health'), findsOneWidget);

    await backFromPage(tester);
    await scrollToLabel(tester, 'On-device only.');
    expect(find.text('On-device only.'), findsOneWidget);
  });

  testWidgets('shows the connected status and the pending uploads', (
    tester,
  ) async {
    final session = SleepSession(
      startedAt: DateTime(2026, 10, 20, 22),
      endedAt: DateTime(2026, 10, 21, 6),
    );

    await pumpSettings(
      tester,
      source: SleepDataSource.healthConnect,
      healthSyncStore: FakeHealthSyncStore()..addLocal(session),
    );

    await openSleepDataPage(tester);
    await scrollToLabel(tester, 'Status');
    expect(find.text('Connected · 1 pending'), findsOneWidget);
  });

  testWidgets('downloads every Health Connect session into the local copy', (
    tester,
  ) async {
    final session = HealthSleepSession(
      uuid: 'record-1',
      startedAt: DateTime(2026, 10, 20, 22),
      endedAt: DateTime(2026, 10, 21, 6),
    );
    final healthSyncStore = FakeHealthSyncStore();

    await pumpSettings(
      tester,
      gateway: FakeHealthConnectGateway(sessions: [session]),
      healthSyncStore: healthSyncStore,
    );

    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import');

    expect(find.text('Download from Google Health?'), findsOneWidget);
    expect(
      find.textContaining('Local sessions are not changed.'),
      findsOneWidget,
    );

    await tapDialogLabel(tester, 'Download all');

    expect(find.text('Download complete'), findsOneWidget);
    expect(find.text('1 session added'), findsOneWidget);
    expect(healthSyncStore.rows, hasLength(1));
    expect(healthSyncStore.rows.single.healthRecordId, 'record-1');

    await tapLabel(tester, 'Close');
    expect(find.text('Download complete'), findsNothing);
  });

  testWidgets('a download without history access copies the last 30 days', (
    tester,
  ) async {
    final recent = HealthSleepSession(
      uuid: 'recent',
      startedAt: DateTime(2026, 10, 20, 22),
      endedAt: DateTime(2026, 10, 21, 6),
    );
    final old = HealthSleepSession(
      uuid: 'old',
      startedAt: DateTime(2026, 8, 1, 22),
      endedAt: DateTime(2026, 8, 2, 6),
    );
    final gateway = FakeHealthConnectGateway(
      sessions: [recent, old],
      historyPermission: false,
      grantHistoryOnRequest: false,
    );
    final healthSyncStore = FakeHealthSyncStore();

    await pumpSettings(
      tester,
      gateway: gateway,
      healthSyncStore: healthSyncStore,
    );

    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import');
    expect(
      find.textContaining('without it, only the last 30 days'),
      findsOneWidget,
    );
    await tapDialogLabel(tester, 'Download all');

    expect(find.text('Download complete'), findsOneWidget);
    expect(find.textContaining('1 session added'), findsOneWidget);
    expect(
      find.textContaining('Only the last 30 days were downloaded.'),
      findsOneWidget,
    );
    expect(gateway.historyPermissionRequestCalls, 1);
    expect(healthSyncStore.rows.single.healthRecordId, 'recent');
  });

  testWidgets('send local history uploads pending and restored sessions', (
    tester,
  ) async {
    final older = SleepSession(
      startedAt: DateTime(2026, 10, 18, 22),
      endedAt: DateTime(2026, 10, 19, 6),
    );
    final newer = SleepSession(
      startedAt: DateTime(2026, 10, 19, 22),
      endedAt: DateTime(2026, 10, 20, 6),
    );
    final gateway = FakeHealthConnectGateway();
    final healthSyncStore = FakeHealthSyncStore()
      ..addLocal(older, blocked: true)
      ..addLocal(newer);

    await pumpSettings(
      tester,
      gateway: gateway,
      healthSyncStore: healthSyncStore,
    );

    await openSleepDataPage(tester);
    expect(find.text('Sync'), findsNothing);
    expect(find.text('Add'), findsNothing);
    await tapLabel(tester, 'Send local history');
    expect(find.text('Send local history?'), findsOneWidget);

    await tapDialogLabel(tester, 'Send history');

    expect(find.text('History sent'), findsOneWidget);
    expect(find.text('2 sessions sent to Google Health'), findsOneWidget);
    expect(gateway.writes.map((write) => write.startedAt), [
      older.startedAt,
      newer.startedAt,
    ]);
    expect(healthSyncStore.rows.every((row) => !row.healthSyncBlocked), isTrue);
    expect(healthSyncStore.rows.where((row) => row.isPendingUpload), isEmpty);

    await tapLabel(tester, 'Close');
  });

  testWidgets('send local history warns about sessions added manually', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openSleepDataPage(tester);

    await tapLabel(tester, 'Send local history');

    expect(find.text('Send local history?'), findsOneWidget);
    expect(find.textContaining('may appear twice'), findsOneWidget);

    await tapDialogLabel(tester, 'Cancel');
  });

  testWidgets('send local history explains when there is nothing to send', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openSleepDataPage(tester);

    await tapLabel(tester, 'Send local history');
    await tapDialogLabel(tester, 'Send history');

    expect(find.text('No sessions sent'), findsOneWidget);
    expect(find.text('No sessions are pending upload.'), findsOneWidget);
  });

  testWidgets('a denied read permission explains the download failure', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      gateway: FakeHealthConnectGateway(
        readPermission: false,
        grantReadOnRequest: false,
      ),
    );

    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import');
    await tapDialogLabel(tester, 'Download all');

    expect(find.text("Couldn't download"), findsOneWidget);
    expect(
      find.text('Google Health needs permission to read sleep.'),
      findsOneWidget,
    );

    await tapLabel(tester, 'Close');
  });

  testWidgets(
    'the first switch to Google Health offers to copy local sessions',
    (tester) async {
      final session = SleepSession(
        startedAt: DateTime(2026, 10, 20, 22),
        endedAt: DateTime(2026, 10, 21, 6),
      );
      final gateway = FakeHealthConnectGateway();
      final healthSyncStore = FakeHealthSyncStore()
        ..addLocal(session, blocked: true);

      await pumpSettings(
        tester,
        gateway: gateway,
        healthSyncStore: healthSyncStore,
      );

      await chooseSource(tester, 'Google Health');

      expect(find.text('Send local history?'), findsOneWidget);
      expect(
        find.textContaining('including sessions restored from a backup'),
        findsOneWidget,
      );

      await tapDialogLabel(tester, 'Send history');

      expect(find.text('History sent'), findsOneWidget);
      expect(find.text('1 session sent to Google Health'), findsOneWidget);
      expect(gateway.writes, hasLength(1));

      await tapLabel(tester, 'Close');
    },
  );

  testWidgets('switching with no local history does not prompt', (
    tester,
  ) async {
    await pumpSettings(tester);

    await chooseSource(tester, 'Google Health');

    expect(find.text('Send local history?'), findsNothing);
    expect(find.text('Connected'), findsOneWidget);
  });

  testWidgets('Connect requests permissions again after a revoke', (
    tester,
  ) async {
    final gateway = FakeHealthConnectGateway(
      readPermission: false,
      writePermission: false,
      grantReadOnRequest: true,
      grantWriteOnRequest: true,
    );

    await pumpSettings(
      tester,
      source: SleepDataSource.healthConnect,
      gateway: gateway,
    );

    await openSleepDataPage(tester);
    await scrollToLabel(tester, 'Status');
    expect(find.text('Permission needed'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);

    await tapLabel(tester, 'Connect');

    expect(gateway.permissionRequestCalls, 1);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Connect'), findsNothing);
  });

  testWidgets('Install opens the store when Health Connect is missing', (
    tester,
  ) async {
    final gateway = FakeHealthConnectGateway(
      availability: HealthConnectAvailability.unavailable,
    );

    await pumpSettings(
      tester,
      source: SleepDataSource.healthConnect,
      gateway: gateway,
    );

    await openSleepDataPage(tester);
    await scrollToLabel(tester, 'Status');
    expect(find.text('Not available'), findsOneWidget);
    expect(find.text('Install'), findsOneWidget);

    await tapLabel(tester, 'Install');

    expect(gateway.installCalls, 1);
  });

  testWidgets('asks to install an update when Health Connect is outdated', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      source: SleepDataSource.healthConnect,
      gateway: FakeHealthConnectGateway(
        availability: HealthConnectAvailability.updateRequired,
      ),
    );

    await openSleepDataPage(tester);
    await scrollToLabel(tester, 'Status');
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Install'), findsOneWidget);
  });

  testWidgets('Google Health status fits at 200% text', (tester) async {
    await pumpSettings(
      tester,
      source: SleepDataSource.healthConnect,
      gateway: FakeHealthConnectGateway(
        readPermission: false,
        writePermission: false,
      ),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);

    await openSleepDataPage(tester);
    await scrollToLabel(tester, 'Status');
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Permission needed'), findsOneWidget);

    await scrollToLabel(tester, 'Connect');
    expect(find.text('Connect'), findsOneWidget);

    for (final label in [
      'Status',
      'Permission needed',
      'Connect',
      'Send local history',
    ]) {
      var finder = find.text(label);
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }
      finder = find.text(label).last;
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '$label is truncated at 200% text',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the stats summary row opens the picker and saves a block', (
    tester,
  ) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');

    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);
    expect(find.text('Current block: Sleep duration'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);
    final header = tester.widget<DecoratedBox>(
      find.byKey(const Key('stats-summary-picker-header-divider')),
    );
    final headerDecoration = header.decoration as BoxDecoration;
    expect(headerDecoration.border?.bottom.width, 1);
    expect(
      tester
          .getTopLeft(find.byKey(const Key('stats-summary-picker-surface')))
          .dy,
      closeTo(160, 1),
    );

    await tapLabel(tester, 'Key metrics');
    await tester.pumpAndSettle();

    expect(find.byType(StatsSummaryPickerSheet), findsNothing);
    expect(store.statsSummarySaves, [StatsSummaryOption.keyMetrics]);
    expect(find.text('Key metrics'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(
      container.read(statsSummaryControllerProvider),
      StatsSummaryOption.keyMetrics,
    );
  });

  testWidgets('scrolls to a lower summary block and saves it', (tester) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');
    await tapPickerLabel(tester, 'Key data');

    expect(find.byType(StatsSummaryPickerSheet), findsNothing);
    expect(store.statsSummarySaves, [StatsSummaryOption.keyData]);
    expect(find.text('Key data'), findsOneWidget);
  });

  testWidgets('dragging the summary picker handle down closes it', (
    tester,
  ) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');
    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('stats-summary-picker-handle')),
      const Offset(0, 520),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StatsSummaryPickerSheet), findsNothing);
    expect(store.statsSummarySaves, isEmpty);
  });

  testWidgets('a short handle drag snaps back to 80 percent', (tester) async {
    await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');
    await tester.drag(
      find.byKey(const Key('stats-summary-picker-handle')),
      const Offset(0, 80),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);
    expect(
      tester
          .getTopLeft(find.byKey(const Key('stats-summary-picker-surface')))
          .dy,
      closeTo(160, 1),
    );
  });

  testWidgets('a short body drag snaps back to 80 percent', (tester) async {
    await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');
    await tester.drag(
      find.byKey(const Key('stats-summary-picker-list')),
      const Offset(0, 80),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);
    expect(
      tester
          .getTopLeft(find.byKey(const Key('stats-summary-picker-surface')))
          .dy,
      closeTo(160, 1),
    );
  });

  testWidgets('dragging the summary picker body down closes it', (
    tester,
  ) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');
    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('stats-summary-picker-list')),
      const Offset(0, 520),
    );
    await tester.pumpAndSettle();

    expect(find.byType(StatsSummaryPickerSheet), findsNothing);
    expect(store.statsSummarySaves, isEmpty);
  });

  testWidgets('closing the stats summary picker changes nothing', (
    tester,
  ) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Stats summary');
    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);

    await tester.tap(find.byIcon(M3EIcons.close));
    await tester.pumpAndSettle();

    expect(find.byType(StatsSummaryPickerSheet), findsNothing);
    expect(store.statsSummarySaves, isEmpty);
    expect(find.text('Sleep duration'), findsOneWidget);
  });

  testWidgets('the stats summary picker fits at 200% text', (tester) async {
    await pumpSettings(tester, textScale: 2);

    await tapLabel(tester, 'Stats summary');
    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byKey(const Key('stats-summary-picker-list')),
      const Offset(0, -2400),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(StatsSummaryPickerSheet), findsOneWidget);
  });

  testWidgets('the sleep goal row opens the picker and saves a goal', (
    tester,
  ) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Sleep goal');
    expect(find.text('6h'), findsOneWidget);
    expect(find.text('8h'), findsNWidgets(2));

    await tapDialogLabel(tester, '6h 30m');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(store.sleepGoalSaves, [const Duration(hours: 6, minutes: 30)]);
    expect(find.text('6h 30m'), findsOneWidget);
    expect(find.text('a night'), findsOneWidget);
  });

  testWidgets('closing the sleep goal picker changes nothing', (tester) async {
    final store = await pumpSettings(tester);

    await tapLabel(tester, 'Sleep goal');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(store.sleepGoalSaves, isEmpty);
    expect(find.text('8h'), findsOneWidget);
    expect(find.text('a night'), findsOneWidget);
  });

  testWidgets('the sleep goal picker fits at 200% text in Spanish', (
    tester,
  ) async {
    await pumpSettings(
      tester,
      initialLanguage: AppLanguage.spanish,
      textScale: 2,
    );

    await tapLabel(tester, 'Objetivo de sueño');

    expect(find.text('Aplicar'), findsOneWidget);
    expect(find.text('6 h'), findsOneWidget);
    expect(find.text('10 h'), findsOneWidget);
    expect(find.text('8 h'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('applying a theme updates the row and saves it', (tester) async {
    final store = await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Theme');

    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    expect(find.text('System'), findsNWidgets(2));
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('AMOLED'), findsOneWidget);

    await tapLabel(tester, 'Dark');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(store.saves, [AppThemeMode.dark]);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsNothing);
  });

  testWidgets('applying AMOLED updates the row and saves it', (tester) async {
    final store = await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Theme');
    await tapLabel(tester, 'AMOLED');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(store.saves, [AppThemeMode.amoled]);
    expect(find.text('AMOLED'), findsOneWidget);
    expect(find.text('System'), findsNothing);
  });

  testWidgets('cancelling the theme dialog changes nothing', (tester) async {
    final store = await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Theme');
    await tapLabel(tester, 'Light');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(store.saves, isEmpty);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsNothing);
  });

  testWidgets('applying a time format updates the row and saves it', (
    tester,
  ) async {
    final store = await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Time format');

    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    expect(find.text('12-hour'), findsNWidgets(2));
    expect(find.text('24-hour'), findsOneWidget);

    await tapDialogLabel(tester, '24-hour');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(store.timeFormatSaves, [AppTimeFormat.twentyFourHour]);
    expect(find.text('24-hour'), findsOneWidget);
    expect(find.text('12-hour'), findsNothing);
  });

  testWidgets('cancelling the time format dialog changes nothing', (
    tester,
  ) async {
    final store = await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Time format');
    await tapDialogLabel(tester, '24-hour');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(store.timeFormatSaves, isEmpty);
    expect(find.text('12-hour'), findsOneWidget);
    expect(find.text('24-hour'), findsNothing);
  });

  testWidgets('shows the saved 24-hour format', (tester) async {
    await pumpSettings(tester, initialTimeFormat: AppTimeFormat.twentyFourHour);
    await openAppearancePage(tester);

    expect(find.text('24-hour'), findsOneWidget);
    expect(find.text('12-hour'), findsNothing);
  });

  testWidgets('language dialog offers only English and Español', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Language');

    expect(find.text('English'), findsNWidgets(2));
    expect(find.text('Español'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Español'), findsNothing);
  });

  testWidgets('applying a language updates the screen and saves it', (
    tester,
  ) async {
    final store = await pumpSettings(tester);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Language');
    await tapLabel(tester, 'Español');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(store.languageSaves, [AppLanguage.spanish]);
    expect(find.text('Apariencia'), findsOneWidget);
    expect(find.text('Idioma'), findsOneWidget);
    expect(find.text('Español'), findsOneWidget);
    expect(find.text('English'), findsNothing);
  });

  testWidgets('Spanish settings fit at 200% text', (tester) async {
    await pumpSettings(
      tester,
      initialLanguage: AppLanguage.spanish,
      version: const AppVersion(version: '0.1.0', buildNumber: '1'),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);

    Future<void> checkLabel(String label) async {
      final finder = find.text(label);
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          160,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(finder.first);
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '$label is truncated at 200% text',
      );
    }

    for (final label in [
      'Ajustes',
      'Objetivo de sueño',
      '8 h',
      'por noche',
      'Aviso de sueño',
      'Desactivado',
      'Sueño en curso',
      'Datos de sueño',
      'Apariencia',
      'Sistema · 12 horas · Español',
      'Resumen de estadísticas',
      'Duración del sueño',
      'Sleepy3',
      'Versión 0.1.0',
      'Buscar actualizaciones',
      'Comprueba si hay una versión más reciente en GitHub.',
      'Licencias',
      'Solo en este dispositivo.',
    ]) {
      await checkLabel(label);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('hides the version and update action when unknown', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(find.textContaining('Version'), findsNothing);
    expect(find.text('Check for updates'), findsNothing);

    await scrollToLabel(tester, 'Licenses');
    expect(find.text('Licenses'), findsOneWidget);
  });

  testWidgets('checks for updates and opens the APK download', (tester) async {
    final launcher = FakeUpdateLinkLauncher();
    final release = testRelease('0.4.0');
    final store = await pumpSettings(
      tester,
      version: const AppVersion(version: '0.3.1', buildNumber: '1'),
      releaseGateway: FakeAppReleaseGateway(release),
      updateLinkLauncher: launcher,
    );

    await tapLabel(tester, 'Check for updates');

    expect(
      find.text('Version 0.4.0 is available. Tap to download the APK.'),
      findsOneWidget,
    );

    await tapLabel(tester, 'Download');

    expect(launcher.uris, [release.apkUrl]);
    expect(store.updatePromptPreferences.dismissedVersion, '0.4.0');
  });

  testWidgets('announces the current theme, version and source', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpSettings(
        tester,
        version: const AppVersion(version: '0.1.0', buildNumber: '1'),
      );

      await scrollToLabel(tester, 'Appearance');
      expect(
        find.bySemanticsLabel('Appearance. System · 12-hour · English'),
        findsOneWidget,
      );

      await scrollToLabel(tester, 'Version 0.1.0');
      expect(find.bySemanticsLabel('Version, 0.1.0'), findsOneWidget);

      await scrollToLabel(tester, 'Sleep data');
      expect(find.bySemanticsLabel(RegExp('Sleep data')), findsWidgets);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('theme dialog fits at 200% text', (tester) async {
    await pumpSettings(tester, textScale: 2);
    await openAppearancePage(tester);

    await tapLabel(tester, 'Theme');

    expect(tester.takeException(), isNull);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    for (final label in ['System', 'Light', 'Dark', 'AMOLED']) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(label).last,
      );
      expect(paragraph.didExceedMaxLines, isFalse);
    }
  });

  testWidgets('opens the license page', (tester) async {
    await pumpSettings(
      tester,
      version: const AppVersion(version: '0.1.0', buildNumber: '1'),
    );

    await tapLabel(tester, 'Licenses');

    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('GNU General Public License v3.0'), findsOneWidget);
  });

  testWidgets('fits at 360dp and 200% text', (tester) async {
    await pumpSettings(
      tester,
      version: const AppVersion(version: '0.1.0', buildNumber: '1'),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);

    Future<void> checkLabel(String label) async {
      final finder = find.text(label);
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          160,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(finder.first);
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '$label is truncated at 200% text',
      );
    }

    for (final label in [
      'Settings',
      'Sleep goal',
      '8h',
      'a night',
      'Sleep reminder',
      'Off',
      'Sleep in progress',
      'Sleep data',
      'Appearance',
      'System · 12-hour · English',
      'Stats summary',
      'Sleep duration',
      'Sleepy3',
      'Version 0.1.0',
      'Check for updates',
      'See if a newer version is on GitHub.',
      'Licenses',
      'On-device only.',
    ]) {
      await checkLabel(label);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('appearance page fits at 200% text', (tester) async {
    await pumpSettings(tester);
    await openAppearancePage(tester);

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final label in [
      'Appearance',
      'Theme',
      'System',
      'Time format',
      '12-hour',
      'Language',
      'English',
    ]) {
      await scrollToLabel(tester, label);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(label).first,
      );
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '$label is truncated at 200% text',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the AMOLED label fits the appearance row at 200% text', (
    tester,
  ) async {
    await pumpSettings(tester, initial: AppThemeMode.amoled);
    await openAppearancePage(tester);

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    await scrollToLabel(tester, 'AMOLED');
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('AMOLED').first,
    );
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sleep data page fits at 200% text', (tester) async {
    await pumpSettings(tester);
    await openSleepDataPage(tester);

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final label in [
      'Sleep data',
      'Source',
      'Local',
      'Import',
      'Google Health',
      'Status',
      'Send local history',
      'Copy pending sessions to Google Health.',
      'Data',
      'Export history',
      'Import history',
    ]) {
      await scrollToLabel(tester, label);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(label).first,
      );
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '$label is truncated at 200% text',
      );
    }
    expect(tester.takeException(), isNull);
  });

  SleepHistoryFile historyFile(
    Iterable<SleepHistoryEntry> sessions, {
    int invalid = 0,
  }) {
    final ordered = [...sessions]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return SleepHistoryFile(
      exportedAt: DateTime(2026, 10, 21, 6, 20),
      sessions: List.unmodifiable(ordered),
      invalidEntries: invalid,
    );
  }

  SleepHistoryEntry entry(DateTime startedAt, DateTime endedAt) {
    return SleepHistoryEntry(startedAt: startedAt, endedAt: endedAt);
  }

  testWidgets('shows the Data section with export and import rows', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openSleepDataPage(tester);

    await scrollToLabel(tester, 'Data');
    expect(find.text('Data'), findsOneWidget);
    expect(find.text('Export history'), findsOneWidget);
    expect(
      find.text('Save the history shown in Stats to a file.'),
      findsOneWidget,
    );
    expect(find.text('Import history'), findsOneWidget);
    expect(
      find.text('Restore sleep history from a Sleepy3 file.'),
      findsOneWidget,
    );
  });

  testWidgets('announces the Data rows with their support text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpSettings(tester);
      await openSleepDataPage(tester);
      await scrollToLabel(tester, 'Export history');

      expect(find.bySemanticsLabel('Export history'), findsOneWidget);
      expect(find.bySemanticsLabel('Import history'), findsOneWidget);
      final node = tester.getSemantics(find.bySemanticsLabel('Export history'));
      expect(
        node.getSemanticsData().hint,
        'Save the history shown in Stats to a file.',
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('exports the local history to a JSON file', (tester) async {
    final gateway = FakeSleepHistoryFileGateway();
    final sleepStore = FakeSleepSessionStore(
      snapshot: SleepSnapshot(
        closedSessions: [
          SleepSession(
            startedAt: DateTime(2026, 10, 18, 22),
            endedAt: DateTime(2026, 10, 19, 6),
            localId: 1,
          ),
          SleepSession(
            startedAt: DateTime(2026, 10, 20, 22),
            endedAt: DateTime(2026, 10, 21, 6),
            localId: 2,
          ),
        ],
      ),
    );

    await pumpSettings(
      tester,
      historyFileGateway: gateway,
      sleepStore: sleepStore,
    );
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Export history');

    expect(gateway.saveCalls, 1);
    expect(gateway.savedFileName, 'sleepy3-history-2026-10-21.json');
    expect(gateway.savedDialogTitle, 'Export sleep history');
    final file = SleepHistoryFile.decode(gateway.savedContents!);
    expect(file.sessions, hasLength(2));
    expect(file.sessions.first.startedAt, DateTime(2026, 10, 18, 22));
    expect(find.text('2 sessions exported'), findsOneWidget);
  });

  testWidgets(
    'exports the Google Health history when the local copy is empty',
    (tester) async {
      final gateway = FakeHealthConnectGateway(
        sessions: [
          HealthSleepSession(
            uuid: 'record-1',
            startedAt: DateTime(2026, 10, 20, 22),
            endedAt: DateTime(2026, 10, 21, 6),
            sourceId: 'com.sleepy3.app',
            sourceName: 'Sleepy3',
          ),
          HealthSleepSession(
            uuid: 'record-2',
            startedAt: DateTime(2026, 10, 19, 22),
            endedAt: DateTime(2026, 10, 20, 6),
            sourceId: 'com.sec.android.app.shealth',
            sourceName: 'Samsung Health',
          ),
        ],
      );
      final historyGateway = FakeSleepHistoryFileGateway();

      await pumpSettings(
        tester,
        source: SleepDataSource.healthConnect,
        gateway: gateway,
        historyFileGateway: historyGateway,
      );
      await openSleepDataPage(tester);
      await tapLabel(tester, 'Export history');

      expect(historyGateway.saveCalls, 1);
      final file = SleepHistoryFile.decode(historyGateway.savedContents!);
      expect(file.sessions, hasLength(2));
      expect(file.sessions.every((entry) => entry.isDownloaded), isTrue);
      expect(file.sessions.last.healthRecordId, 'record-1');
      expect(file.sessions.last.sourceId, 'com.sleepy3.app');
      expect(find.text('2 sessions exported'), findsOneWidget);
    },
  );

  testWidgets('an empty history is not exported', (tester) async {
    final gateway = FakeSleepHistoryFileGateway();

    await pumpSettings(tester, historyFileGateway: gateway);
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Export history');

    expect(gateway.saveCalls, 0);
    expect(find.text('There is no sleep history to export.'), findsOneWidget);
  });

  testWidgets('cancelling the save dialog leaves no message', (tester) async {
    final gateway = FakeSleepHistoryFileGateway(saveResult: false);
    final sleepStore = FakeSleepSessionStore(
      snapshot: SleepSnapshot(
        closedSessions: [
          SleepSession(
            startedAt: DateTime(2026, 10, 20, 22),
            endedAt: DateTime(2026, 10, 21, 6),
            localId: 1,
          ),
        ],
      ),
    );

    await pumpSettings(
      tester,
      historyFileGateway: gateway,
      sleepStore: sleepStore,
    );
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Export history');

    expect(gateway.saveCalls, 1);
    expect(find.textContaining('exported'), findsNothing);
  });

  testWidgets('an export failure shows a message', (tester) async {
    final gateway = FakeSleepHistoryFileGateway(
      saveError: StateError('save failed'),
    );
    final sleepStore = FakeSleepSessionStore(
      snapshot: SleepSnapshot(
        closedSessions: [
          SleepSession(
            startedAt: DateTime(2026, 10, 20, 22),
            endedAt: DateTime(2026, 10, 21, 6),
            localId: 1,
          ),
        ],
      ),
    );

    await pumpSettings(
      tester,
      historyFileGateway: gateway,
      sleepStore: sleepStore,
    );
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Export history');

    expect(
      find.text("Couldn't export your sleep history. Try again."),
      findsOneWidget,
    );
  });

  testWidgets('previews and imports a history file', (tester) async {
    final existing = SleepSession(
      startedAt: DateTime(2026, 10, 18, 22),
      endedAt: DateTime(2026, 10, 19, 6),
      localId: 1,
    );
    final newSession = SleepSession(
      startedAt: DateTime(2026, 10, 20, 22),
      endedAt: DateTime(2026, 10, 21, 6),
    );
    final file = jsonEncode({
      'format': sleepHistoryFileFormat,
      'version': 1,
      'exportedAt': '2026-10-21T06:20:00.000Z',
      'sessions': [
        {
          'startedAtMillis': existing.startedAt.millisecondsSinceEpoch,
          'endedAtMillis': existing.endedAt!.millisecondsSinceEpoch,
        },
        {
          'startedAtMillis': newSession.startedAt.millisecondsSinceEpoch,
          'endedAtMillis': newSession.endedAt!.millisecondsSinceEpoch,
        },
        // Zero-length during an import: valid JSON, unimportable entry.
        {
          'startedAtMillis': newSession.startedAt.millisecondsSinceEpoch,
          'endedAtMillis': newSession.startedAt.millisecondsSinceEpoch,
        },
      ],
    });
    final gateway = FakeSleepHistoryFileGateway(pickContents: file);
    final sleepStore = FakeSleepSessionStore(
      snapshot: SleepSnapshot(closedSessions: [existing]),
    );

    await pumpSettings(
      tester,
      historyFileGateway: gateway,
      sleepStore: sleepStore,
    );
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import history');

    expect(gateway.pickCalls, 1);
    expect(find.text('Import history?'), findsOneWidget);
    expect(
      find.textContaining('This file contains 2 sessions'),
      findsOneWidget,
    );
    expect(find.text('1 new session will be added.'), findsOneWidget);
    expect(
      find.text('1 session is already in your history and will be skipped.'),
      findsOneWidget,
    );
    expect(find.text('Imported sessions are stored locally.'), findsOneWidget);
    expect(
      find.text(
        'Use Send local history in the Google Health section to send them later.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Sessions from Google Health stay read-only.'),
      findsNothing,
    );
    expect(
      find.text("1 session in the file can't be imported."),
      findsOneWidget,
    );

    await tapDialogLabel(tester, 'Import');

    expect(find.text('Import complete'), findsOneWidget);
    expect(find.text('1 session added · 2 sessions skipped'), findsOneWidget);
    expect(sleepStore.inserted, hasLength(1));
    expect(sleepStore.inserted.single.startedAt, newSession.startedAt);

    await tapDialogLabel(tester, 'Close');
    expect(find.text('Import complete'), findsNothing);
  });

  testWidgets('a downloaded-only import explains read-only copies', (
    tester,
  ) async {
    final file = historyFile([
      SleepHistoryEntry(
        startedAt: DateTime(2026, 10, 20, 22),
        endedAt: DateTime(2026, 10, 21, 6),
        isDownloaded: true,
        healthRecordId: 'record-1',
        sourceId: 'com.sec.android.app.shealth',
      ),
    ]);
    final gateway = FakeSleepHistoryFileGateway(pickContents: file.encode());

    await pumpSettings(tester, historyFileGateway: gateway);
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import history');

    expect(find.text('Imported sessions are stored locally.'), findsOneWidget);
    expect(
      find.text(
        'Use Send local history in the Google Health section to send them later.',
      ),
      findsNothing,
    );
    expect(
      find.text('Sessions from Google Health stay read-only.'),
      findsOneWidget,
    );

    await tapDialogLabel(tester, 'Cancel');
  });

  testWidgets('a duplicate-only file offers nothing new', (tester) async {
    final existing = SleepSession(
      startedAt: DateTime(2026, 10, 20, 22),
      endedAt: DateTime(2026, 10, 21, 6),
      localId: 1,
    );
    final gateway = FakeSleepHistoryFileGateway(
      pickContents: historyFile([entry(existing.startedAt, existing.endedAt!)])
          .encode(),
    );

    await pumpSettings(
      tester,
      historyFileGateway: gateway,
      sleepStore: FakeSleepSessionStore(
        snapshot: SleepSnapshot(closedSessions: [existing]),
      ),
    );
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import history');

    expect(find.text('Nothing new to import.'), findsOneWidget);
    final importButton = tester.widget<M3EButton>(
      find.descendant(
        of: find.byType(M3EDialog),
        matching: find.widgetWithText(M3EButton, 'Import'),
      ),
    );
    expect(importButton.onPressed, isNull);

    await tapDialogLabel(tester, 'Cancel');
  });

  testWidgets('an invalid file explains what to choose', (tester) async {
    final gateway = FakeSleepHistoryFileGateway(
      pickContents: '{"format":"other","version":1,"sessions":[]}',
    );

    await pumpSettings(tester, historyFileGateway: gateway);
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import history');

    expect(find.text("Couldn't import this file"), findsOneWidget);
    expect(
      find.text('Choose a Sleepy3 sleep history file (.json).'),
      findsOneWidget,
    );

    await tapDialogLabel(tester, 'Close');
  });

  testWidgets('a newer file asks to update the app', (tester) async {
    final gateway = FakeSleepHistoryFileGateway(
      pickContents:
          '{"format":"$sleepHistoryFileFormat","version":2,'
          '"sessions":[]}',
    );

    await pumpSettings(tester, historyFileGateway: gateway);
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import history');

    expect(
      find.text(
        'This file was created by a newer version of Sleepy3. '
        'Update the app and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a file without sessions is not imported', (tester) async {
    final gateway = FakeSleepHistoryFileGateway(
      pickContents:
          '{"format":"$sleepHistoryFileFormat","version":1,'
          '"sessions":[]}',
    );

    await pumpSettings(tester, historyFileGateway: gateway);
    await openSleepDataPage(tester);
    await tapLabel(tester, 'Import history');

    expect(
      find.text('This file has no sleep sessions to import.'),
      findsOneWidget,
    );
  });
}
