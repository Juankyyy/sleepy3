import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/sleepy3_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../application/monthly_recap_providers.dart';
import '../../domain/sleep_recap.dart';
import '../sleep_recap_screen.dart';

final recapDebugResetEnabledProvider = Provider<bool>((ref) => kDebugMode);

class MonthlyRecapButton extends ConsumerWidget {
  const MonthlyRecapButton({
    super.key,
    required this.window,
    required this.isStatsVisible,
  });

  final SleepRecapWindow window;
  final bool isStatsVisible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final recap = ref.watch(monthlyRecapProvider(window.endExclusive));
    final seen = ref.watch(monthlyRecapSeenProvider(window.monthKey)).value;
    final hasData = recap?.history.hasData == true;
    final isNew = hasData && seen == false;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animate =
        isNew &&
        isStatsVisible &&
        !reduceMotion &&
        (ModalRoute.isCurrentOf(context) ?? true);
    final canReset =
        kDebugMode &&
        hasData &&
        seen == true &&
        ref.watch(recapDebugResetEnabledProvider);
    final label = isNew
        ? l10n.recapNewAction
        : hasData && seen == true
        ? l10n.recapReplayAction
        : l10n.recapMonthlyTitle;

    return M3EButton(
      key: const Key('monthly-recap-button'),
      style: isNew ? M3EButtonStyle.filled : M3EButtonStyle.outlined,
      decoration: M3EButtonDecoration(
        textStyle: Sleepy3Theme.brandTitle(
          theme.typography.baseline.labelLarge,
        ),
        backgroundColor: isNew ? WidgetStatePropertyAll(scheme.primary) : null,
        foregroundColor: isNew
            ? WidgetStatePropertyAll(scheme.onPrimary)
            : null,
        side: isNew
            ? null
            : WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        backgroundBuilder: animate
            ? (context, states, child) => _RecapSheen(
                key: ValueKey(window.monthKey),
                // White reads over indigo, while the pale lavender needs
                // a deeper band from the same palette.
                tint: theme.brightness == Brightness.dark
                    ? Sleepy3Theme.brandIndigo.withValues(alpha: 0.30)
                    : const Color(0x42FFFFFF),
                child: child,
              )
            : null,
      ),
      tooltip: label,
      semanticLabel: label,
      onPressed: () => _open(context, reduceMotion),
      onLongPress: canReset
          ? () => ref
                .read(monthlyRecapSeenProvider(window.monthKey).notifier)
                .resetForDebug()
          : null,
      child: Text(l10n.recapButtonLabel),
    );
  }

  void _open(BuildContext context, bool reduceMotion) {
    final screen = SleepRecapScreen(window: window);
    final route = reduceMotion
        ? PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => screen,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          )
        : MaterialPageRoute<void>(builder: (_) => screen);
    Navigator.of(context).push(route);
  }
}

/// Paints only the fill. M3EButton clips the layer to its current button shape.
class _RecapSheen extends StatefulWidget {
  const _RecapSheen({super.key, required this.tint, required this.child});

  final Color tint;
  final Widget? child;

  @override
  State<_RecapSheen> createState() => _RecapSheenState();
}

class _RecapSheenState extends State<_RecapSheen>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        key: const Key('monthly-recap-sheen'),
        painter: _RecapSheenPainter(_sweep, widget.tint),
        child: widget.child,
      ),
    );
  }
}

class _RecapSheenPainter extends CustomPainter {
  _RecapSheenPainter(this.sweep, this.tint) : super(repaint: sweep);

  final Animation<double> sweep;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final clear = tint.withValues(alpha: 0);
    // Start and end outside the clip so repeating doesn't flash.
    final x = -3.5 + 5.5 * sweep.value;
    final gradient = LinearGradient(
      begin: Alignment(x, -0.65),
      end: Alignment(x + 1.5, 0.65),
      colors: [clear, tint, clear],
    );
    canvas.drawRect(bounds, Paint()..shader = gradient.createShader(bounds));
  }

  @override
  bool shouldRepaint(_RecapSheenPainter oldDelegate) =>
      oldDelegate.sweep != sweep || oldDelegate.tint != tint;
}
