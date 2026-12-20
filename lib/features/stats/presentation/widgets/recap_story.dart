import 'package:flutter/physics.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/time/clock_format.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/sleep_recap.dart';

class RecapStory extends StatefulWidget {
  const RecapStory({
    super.key,
    required this.recap,
    required this.goal,
    required this.dates,
    required this.source,
    required this.onDone,
    this.limitLabel,
    this.limitNotice,
  });

  final SleepRecap recap;
  final Duration goal;
  final String dates;
  final String source;
  final VoidCallback onDone;
  final String? limitLabel;
  final Widget? limitNotice;

  @override
  State<RecapStory> createState() => _RecapStoryState();
}

enum _Chapter { summary, goal, rhythm, highlight }

typedef _Slide = ({
  _Chapter chapter,
  String title,
  String? value,
  String? spokenValue,
  List<String> details,
});

class _RecapStoryState extends State<RecapStory> {
  final _scroll = ScrollController();
  var _chapter = _Chapter.summary;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(_Chapter chapter) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _chapter = chapter);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final slides = _slides(context);
    final selected = slides.indexWhere((slide) => slide.chapter == _chapter);
    final index = selected < 0 ? 0 : selected;
    final slide = slides[index];
    final last = index == slides.length - 1;
    final step = l10n.recapStep(index + 1, slides.length);
    final captionStyle = theme.typography.baseline.labelMedium.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(widget.dates, style: captionStyle),
                  if (slides.length > 1)
                    Semantics(
                      liveRegion: true,
                      label: l10n.recapSpokenStep(step, slide.title),
                      excludeSemantics: true,
                      child: Text(step, style: captionStyle),
                    ),
                ],
              ),
              if (widget.limitLabel case final label?) ...[
                const SizedBox(height: 4),
                Text(
                  label,
                  style: theme.typography.emphasized.labelMedium.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _RecapPanel(slide: slide),
              const SizedBox(height: 12),
              Text(l10n.recapSource(widget.source), style: captionStyle),
              if (widget.limitNotice case final notice?) ...[
                const SizedBox(height: 12),
                notice,
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OverflowBar(
              spacing: 8,
              overflowSpacing: 4,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                if (index > 0)
                  M3EButton(
                    style: M3EButtonStyle.text,
                    onPressed: () => _show(slides[index - 1].chapter),
                    child: Text(l10n.recapPrevious),
                  ),
                M3EButton(
                  style: M3EButtonStyle.filled,
                  onPressed: last
                      ? widget.onDone
                      : () => _show(slides[index + 1].chapter),
                  child: Text(last ? l10n.recapDone : l10n.recapNext),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<_Slide> _slides(BuildContext context) {
    final l10n = context.l10n;
    final recap = widget.recap;
    final history = recap.history;
    final average = history.average;
    final longest = recap.longestNight;
    final delta = recap.monthlyDelta;
    final bedtime = recap.bedtime;
    final wake = recap.wake;

    String time(Duration time) => formatSessionTime(
      DateTime(2000, 1, 1, time.inHours, time.inMinutes.remainder(60)),
      use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      localeName: l10n.localeName,
    );

    if (average == null) {
      return [
        (
          chapter: _Chapter.summary,
          title: l10n.recapEmptyTitle,
          value: null,
          spokenValue: null,
          details: [
            recap.isPartial ? l10n.recapEmptyPartial : l10n.recapEmptySupport,
          ],
        ),
      ];
    }

    final deltaMinutes = delta == null
        ? null
        : (delta.inMicroseconds / Duration.microsecondsPerMinute).round();
    final goalCount = l10n.recapGoalCount(recap.goalNights, history.nights);
    return [
      (
        chapter: _Chapter.summary,
        title: l10n.recapSummaryTitle,
        value: l10n.formatSleepDuration(history.total),
        spokenValue: l10n.formatSpokenSleepDuration(history.total),
        details: [
          l10n.recapCoverage(history.nights, recap.window.dayCount),
          l10n.recapNightlyAverage(l10n.formatSpokenSleepDuration(average)),
        ],
      ),
      (
        chapter: _Chapter.goal,
        title: l10n.recapGoalTitle,
        value: goalCount,
        spokenValue: null,
        details: [
          l10n.recapGoalSupport(l10n.formatSpokenGoal(widget.goal)),
          if (recap.longestGoalStreak > 0)
            l10n.recapStreak(recap.longestGoalStreak),
        ],
      ),
      if (bedtime != null && wake != null)
        (
          chapter: _Chapter.rhythm,
          title: l10n.recapRhythmTitle,
          value: time(bedtime),
          spokenValue: l10n.recapBedtimeValue(time(bedtime)),
          details: [
            l10n.insightAverageBedtime,
            l10n.recapWakeValue(time(wake)),
          ],
        ),
      if (deltaMinutes != null)
        (
          chapter: _Chapter.highlight,
          title: l10n.recapComparisonTitle,
          value: l10n.formatSignedCompactDuration(
            Duration(minutes: deltaMinutes),
          ),
          spokenValue: switch (deltaMinutes.sign) {
            -1 => l10n.recapLess(
              l10n.formatSpokenGoal(Duration(minutes: -deltaMinutes)),
            ),
            1 => l10n.recapMore(
              l10n.formatSpokenGoal(Duration(minutes: deltaMinutes)),
            ),
            _ => l10n.recapSame,
          },
          details: [
            switch (deltaMinutes.sign) {
              -1 => l10n.recapLessPerNight,
              1 => l10n.recapMorePerNight,
              _ => l10n.recapSame,
            },
          ],
        )
      else if (longest != null)
        (
          chapter: _Chapter.highlight,
          title: l10n.recapLongestTitle,
          value: l10n.formatSleepDuration(longest.total),
          spokenValue: l10n.formatSpokenSleepDuration(longest.total),
          details: [DateFormat.MMMMEEEEd(l10n.localeName).format(longest.date)],
        ),
    ];
  }
}

class _RecapPanel extends StatelessWidget {
  const _RecapPanel({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final (fill, foreground, accent) = switch (slide.chapter) {
      _Chapter.summary => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        scheme.primary,
      ),
      _Chapter.goal => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        scheme.secondary,
      ),
      _Chapter.rhythm => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
        scheme.tertiary,
      ),
      _Chapter.highlight => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        scheme.primary,
      ),
    };

    // The editorial panel and its illustration are Sleepy3 design decisions.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RecapArtwork(
              key: ValueKey(slide.chapter),
              chapter: slide.chapter,
              color: accent,
            ),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                slide.title,
                style: theme.typography.emphasized.headlineSmall.copyWith(
                  color: foreground,
                ),
              ),
            ),
            if (slide.value case final value?) ...[
              const SizedBox(height: 8),
              Text(
                value,
                semanticsLabel: slide.spokenValue,
                style: theme.typography.emphasized.displayMedium.copyWith(
                  color: foreground,
                ),
              ),
            ],
            for (final detail in slide.details) ...[
              const SizedBox(height: 8),
              Text(
                detail,
                style: theme.typography.baseline.bodyLarge.copyWith(
                  color: foreground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecapArtwork extends StatefulWidget {
  const _RecapArtwork({super.key, required this.chapter, required this.color});

  final _Chapter chapter;
  final Color color;

  @override
  State<_RecapArtwork> createState() => _RecapArtworkState();
}

class _RecapArtworkState extends State<_RecapArtwork>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(vsync: this, value: 0.85);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _scale.value = 1;
    } else if (!_scale.isAnimating && _scale.value == 0.85) {
      _scale.animateWith(
        SpringSimulation(
          M3EMotion.expressiveSpatialDefault.toDescription(),
          _scale.value,
          1,
          0,
        ),
      );
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: ScaleTransition(
        scale: _scale,
        child: CustomPaint(
          size: const Size(144, 104),
          painter: _RecapOrbitPainter(widget.chapter, widget.color),
        ),
      ),
    ),
  );
}

class _RecapOrbitPainter extends CustomPainter {
  const _RecapOrbitPainter(this.chapter, this.color);

  final _Chapter chapter;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 144, size.height / 104);
    canvas.drawOval(
      const Rect.fromLTWH(4, 26, 136, 52),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.save();
    canvas.translate(30, 8);
    canvas.scale(88);
    final shape = switch (chapter) {
      _Chapter.summary => MaterialShapes.softBurst,
      _Chapter.goal => MaterialShapes.clover4Leaf,
      _Chapter.rhythm => MaterialShapes.clamShell,
      _Chapter.highlight => MaterialShapes.puffyDiamond,
    };
    canvas.drawPath(shape.toPath(), Paint()..color = color);
    canvas.restore();
    canvas.drawCircle(const Offset(15, 37), 7, Paint()..color = color);
    canvas.drawCircle(const Offset(128, 70), 5, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RecapOrbitPainter oldDelegate) =>
      oldDelegate.chapter != chapter || oldDelegate.color != color;
}
