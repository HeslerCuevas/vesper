import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../actions/action_controls.dart';
import 'grimoire_providers.dart';

/// The weekday (`DateTime.monday` to `DateTime.sunday`) the week starts on in this locale.
int firstWeekdayOf(BuildContext context) {
  final index = MaterialLocalizations.of(context).firstDayOfWeekIndex;
  return index == 0 ? DateTime.sunday : index;
}

/// One day of the calendar: its date, and up to three dots for what is on it. A terracotta
/// dot is for something overdue or due within 24 hours, a warm-stone dot for anything later,
/// a hollow warm-stone ring for a micro-step, and "+N" for the rest. Nothing else is
/// coloured (spec 05, Requirement 2.3).
class DayCell extends ConsumerWidget {
  const DayCell({
    required this.day,
    required this.entries,
    required this.selected,
    required this.today,
    required this.onTap,
    this.inMonth = true,
    this.weekdayLabel,
    super.key,
  });

  final DateTime day;
  final List<CalendarEntry> entries;
  final bool selected;
  final bool today;
  final bool inMonth;
  final VoidCallback onTap;

  /// The week strip puts the weekday's initial above the date.
  final String? weekdayLabel;

  /// How many dots a day shows before "+N".
  static const maxDots = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final l10n = MaterialLocalizations.of(context);
    final ranked = CalendarIndex.byImportance(entries);
    final shown = ranked.take(maxDots).map((e) => e.mark).toList();
    final more = ranked.length - shown.length;
    final urgent = entries.any((e) => e.mark == CalendarMark.urgent);
    final numberColor = urgent
        ? VesperColors.accentText
        : inMonth
        ? VesperColors.textPrimary
        : VesperColors.textSecondary;
    final summary = entries.isEmpty
        ? 'nothing planned'
        : '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'}'
              '${urgent ? ', some overdue or due within a day' : ''}';
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: '${l10n.formatFullDate(day)}, $summary',
      builder: (context, state) => AnimatedContainer(
        duration: VesperMetrics.micro,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: selected || state.hovered ? VesperColors.elevated : null,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: selected ? Border.all(color: VesperColors.hairline) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (weekdayLabel != null) ...[
              Text(weekdayLabel!, style: type.caption),
              const SizedBox(height: VesperMetrics.s1),
            ],
            CustomPaint(
              painter: _TodayRing(show: today),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Center(
                  child: Text(
                    '${day.day}',
                    style: type.label.copyWith(
                      color: numberColor,
                      fontWeight: today || selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 14,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(size: Size(shown.length * 10.0, 10), painter: _DotsPainter(shown)),
                  if (more > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text('+$more', style: type.caption.copyWith(fontSize: 11, height: 1)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayRing extends CustomPainter {
  const _TodayRing({required this.show});

  final bool show;

  @override
  void paint(Canvas canvas, Size size) {
    if (!show) return;
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = VesperColors.mist,
    );
  }

  @override
  bool shouldRepaint(_TodayRing old) => old.show != show;
}

/// Terracotta dots, warm-stone dots and hollow warm-stone rings, left to right.
class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.marks);

  final List<CalendarMark> marks;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 3.0;
    for (final (i, mark) in marks.indexed) {
      final center = Offset(i * 10.0 + 5, size.height / 2);
      switch (mark) {
        case CalendarMark.urgent:
          canvas.drawCircle(center, radius, Paint()..color = VesperColors.accent);
        case CalendarMark.upcoming:
          canvas.drawCircle(center, radius, Paint()..color = VesperColors.mist);
        case CalendarMark.microStep:
          canvas.drawCircle(
            center,
            radius - 0.5,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.25
              ..color = VesperColors.mist,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => !listEquals(old.marks, marks);
}

/// A small icon button: 32 dp visual, 48 dp hit area.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onPressed,
    semanticLabel: label,
    builder: (context, state) => SizedBox.square(
      dimension: VesperMetrics.iconButton + 8,
      child: Center(
        child: Icon(
          icon,
          size: VesperMetrics.iconMedium,
          color: state.hovered ? VesperColors.textPrimary : VesperColors.textSecondary,
        ),
      ),
    ),
  );
}

/// The month grid: a custom 6 by 7 calendar (no calendar package) with a header that steps
/// through months and jumps back to today.
class CalendarMonth extends ConsumerWidget {
  const CalendarMonth({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final l10n = MaterialLocalizations.of(context);
    final month = ref.watch(visibleMonthProvider);
    final selected = ref.watch(selectedDayProvider);
    final today = CalendarDays.dayOf(ref.watch(minuteNowProvider));
    final entries = ref.watch(calendarEntriesProvider);
    final firstWeekday = firstWeekdayOf(context);
    final days = CalendarDays.monthGrid(month, firstWeekday: firstWeekday);
    final labels = [for (var i = 0; i < 7; i++) l10n.narrowWeekdays[(firstWeekday % 7 + i) % 7]];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(l10n.formatMonthYear(month), style: type.drawerTitle),
              ),
            ),
            ActionControlButton(
              label: 'Today',
              semanticLabel: 'Go to today',
              onPressed: () {
                ref.read(selectedDayProvider.notifier).select(today);
                ref.read(visibleMonthProvider.notifier).show(today);
              },
            ),
            _StepButton(
              icon: VesperIcons.previous,
              label: 'Previous month',
              onPressed: () => ref.read(visibleMonthProvider.notifier).step(-1),
            ),
            _StepButton(
              icon: VesperIcons.next,
              label: 'Next month',
              onPressed: () => ref.read(visibleMonthProvider.notifier).step(1),
            ),
          ],
        ),
        const SizedBox(height: VesperMetrics.s3),
        Row(
          children: [
            for (final label in labels)
              Expanded(
                child: Center(child: Text(label, style: type.caption)),
              ),
          ],
        ),
        const SizedBox(height: VesperMetrics.s1),
        LayoutBuilder(
          builder: (context, constraints) {
            final cellHeight = (constraints.maxWidth / 7 * 0.95).clamp(52.0, 84.0);
            return Column(
              children: [
                for (var week = 0; week < 6; week++)
                  SizedBox(
                    height: cellHeight,
                    child: Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final day = days[week * 7 + i];
                                return DayCell(
                                  key: ValueKey('day_${day.year}_${day.month}_${day.day}'),
                                  day: day,
                                  entries: entries[day] ?? const [],
                                  selected: CalendarDays.sameDay(day, selected),
                                  today: CalendarDays.sameDay(day, today),
                                  inMonth: day.month == month.month,
                                  onTap: () {
                                    ref.read(selectedDayProvider.notifier).select(day);
                                    if (day.month != month.month) {
                                      ref.read(visibleMonthProvider.notifier).show(day);
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The compact calendar: the week that holds the selected day, with the month one tap away.
class WeekStrip extends ConsumerWidget {
  const WeekStrip({required this.onOpenMonth, super.key});

  /// Opens the month grid (in a sheet).
  final VoidCallback onOpenMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final l10n = MaterialLocalizations.of(context);
    final selected = ref.watch(selectedDayProvider);
    final today = CalendarDays.dayOf(ref.watch(minuteNowProvider));
    final entries = ref.watch(calendarEntriesProvider);
    final firstWeekday = firstWeekdayOf(context);
    final week = CalendarDays.weekOf(selected, firstWeekday: firstWeekday);
    void move(int days) {
      final next = CalendarDays.addDays(selected, days);
      ref.read(selectedDayProvider.notifier).select(next);
      ref.read(visibleMonthProvider.notifier).show(next);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(l10n.formatMonthYear(selected), style: type.cardTitle),
              ),
            ),
            ActionControlButton(
              label: 'Month',
              icon: VesperIcons.monthView,
              semanticLabel: 'Show the whole month',
              onPressed: onOpenMonth,
            ),
            _StepButton(
              icon: VesperIcons.previous,
              label: 'Previous week',
              onPressed: () => move(-7),
            ),
            _StepButton(icon: VesperIcons.next, label: 'Next week', onPressed: () => move(7)),
          ],
        ),
        const SizedBox(height: VesperMetrics.s2),
        SizedBox(
          height: 84,
          child: Row(
            children: [
              for (final day in week)
                Expanded(
                  child: DayCell(
                    key: ValueKey('week_${day.year}_${day.month}_${day.day}'),
                    day: day,
                    entries: entries[day] ?? const [],
                    selected: CalendarDays.sameDay(day, selected),
                    today: CalendarDays.sameDay(day, today),
                    weekdayLabel: l10n.narrowWeekdays[day.weekday % 7],
                    onTap: () {
                      ref.read(selectedDayProvider.notifier).select(day);
                      ref.read(visibleMonthProvider.notifier).show(day);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
