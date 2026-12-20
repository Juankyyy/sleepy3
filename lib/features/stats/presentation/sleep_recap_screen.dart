import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sleepy3_theme.dart';
import '../../../l10n/l10n.dart';
import '../../health/application/health_history_permission_controller.dart';
import '../../health/application/sleep_data_source_controller.dart';
import '../../health/domain/health_history_access.dart';
import '../../health/domain/sleep_data_source.dart';
import '../../health/presentation/health_history_banner.dart';
import '../../settings/application/sleep_goal_controller.dart';
import '../../sleep_tracking/application/sleep_tracking_controller.dart';
import '../../sleep_tracking/presentation/widgets/sleep_history_status.dart';
import '../application/monthly_recap_providers.dart';
import '../domain/sleep_recap.dart';
import 'widgets/recap_story.dart';

class SleepRecapScreen extends ConsumerWidget {
  const SleepRecapScreen({super.key, required this.window});

  final SleepRecapWindow window;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final state = ref.watch(sleepTrackingControllerProvider);
    final source = ref.watch(sleepDataSourceProvider);
    final goal = ref.watch(sleepGoalProvider);
    final permission = ref.watch(healthHistoryPermissionProvider);
    final recap = ref.watch(monthlyRecapProvider(window.endExclusive));

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: 4),
                    M3EIconButton(
                      variant: M3EIconButtonVariant.standard,
                      icon: const Icon(M3EIcons.close),
                      tooltip: l10n.close,
                      semanticLabel: l10n.close,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.recapMonthlyTitle,
                          style: Sleepy3Theme.brandTitle(
                            theme.typography.emphasized.titleLarge,
                          ).copyWith(color: scheme.onSurface),
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: recap == null
                      ? ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (state.historyStatus == SleepHistoryStatus.error)
                              SleepHistoryErrorCard(
                                onRetry: () => unawaited(
                                  ref
                                      .read(
                                        sleepTrackingControllerProvider
                                            .notifier,
                                      )
                                      .reloadHistory(),
                                ),
                              )
                            else if (MediaQuery.disableAnimationsOf(context))
                              Text(l10n.loadingSleepHistory)
                            else
                              const SleepHistoryLoadingCard(),
                          ],
                        )
                      : RecapStory(
                          key: ValueKey(source),
                          recap: recap,
                          goal: goal,
                          dates: DateFormat.yMMMM(l10n.localeName)
                              .format(window.start),
                          source: source == SleepDataSource.healthConnect
                              ? l10n.sourceHealth
                              : l10n.sourceLocal,
                          limitLabel: recap.isPartial
                              ? l10n.recapPartialTitle
                              : recap.comparisonIsLimited
                              ? l10n.recapComparisonLimited
                              : null,
                          limitNotice:
                              (recap.isPartial || recap.comparisonIsLimited) &&
                                  permission == HealthHistoryAccess.denied
                              ? const HealthHistoryBanner(
                                  padding: EdgeInsets.zero,
                                )
                              : null,
                          onDone: () async {
                            if (recap.history.hasData) {
                              final seen = ref.read(
                                monthlyRecapSeenProvider(window.monthKey)
                                    .notifier,
                              );
                              await seen.markSeen();
                            }
                            if (context.mounted &&
                                ModalRoute.of(context)?.isCurrent == true) {
                              await Navigator.of(context).maybePop();
                            }
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
