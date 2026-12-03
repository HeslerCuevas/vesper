import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/sections.dart';
import '../../app/shell/brand_lockup.dart';
import '../../app/shell/sound_toggle.dart';
import '../../theme/capture_button.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../notifications/notification_center.dart';
import '../search/search_controller.dart';
import '../search/search_filters.dart';
import 'stream_providers.dart';

/// A 32 dp outline icon button with a 48 dp touch target. [filled] is the terracotta
/// Capture variant (white on the deeper fill, 5.05:1).
class QuietIconButton extends StatelessWidget {
  const QuietIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    builder: (context, state) => SizedBox.square(
      dimension: VesperMetrics.minTouchTarget,
      child: Center(
        child: AnimatedContainer(
          duration: VesperMetrics.micro,
          width: VesperMetrics.iconButton,
          height: VesperMetrics.iconButton,
          decoration: BoxDecoration(
            color: filled
                ? VesperColors.accentFill
                : (state.hovered ? VesperColors.elevated : VesperColors.canvas),
            borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
            border: Border.all(color: VesperColors.hairline),
          ),
          child: Icon(
            icon,
            size: VesperMetrics.iconSmall,
            color: filled ? VesperColors.onAccentFill : VesperColors.textPrimary,
          ),
        ),
      ),
    ),
  );
}

/// Phone top bar: the Vesper lockup on the left, then Capture, Sound, Notifications, Search and
/// Settings in one aligned row with 8 dp between them. The sound toggle and the bell live here
/// (not floating over the screen) so they never cover Search and Settings.
class CompactTopBar extends ConsumerWidget {
  const CompactTopBar({
    required this.searchOpen,
    required this.onToggleSearch,
    required this.onCapture,
    super.key,
  });

  final bool searchOpen;
  final VoidCallback onToggleSearch;
  final VoidCallback onCapture;

  /// The gap between the buttons.
  static const double gap = VesperMetrics.s2;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    height: VesperMetrics.minTouchTarget,
    child: Row(
      children: [
        // The lockup gives way before any button can overflow, on a narrow phone or a large
        // text size.
        const Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(fit: BoxFit.scaleDown, child: BrandLockup()),
          ),
        ),
        const SizedBox(width: gap),
        QuietIconButton(
          icon: VesperIcons.capture,
          label: 'Capture',
          onTap: onCapture,
          filled: true,
        ),
        const SizedBox(width: gap),
        const SoundToggle(),
        const SizedBox(width: gap),
        const NotificationBell(),
        const SizedBox(width: gap),
        QuietIconButton(icon: VesperIcons.search, label: 'Search', onTap: onToggleSearch),
        const SizedBox(width: gap),
        QuietIconButton(
          icon: VesperIcons.settings,
          label: 'Settings',
          onTap: () => context.go(VesperSections.settings.path),
        ),
      ],
    ),
  );
}

/// The 40 dp search field (spec 04): typing runs the hybrid search, Esc clears it, and `/` or
/// Ctrl or Cmd K bring the cursor here.
class SearchField extends ConsumerStatefulWidget {
  const SearchField({this.showShortcut = true, this.focusNode, super.key});

  final bool showShortcut;

  /// A focus node of its own. By default the shared one is used, so `/` can reach the field.
  final FocusNode? focusNode;

  static String get shortcutLabel => switch (defaultTargetPlatform) {
    TargetPlatform.macOS || TargetPlatform.iOS => '\u2318 K',
    _ => 'Ctrl K',
  };

  @override
  ConsumerState<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<SearchField> {
  late final TextEditingController _text;

  @override
  void initState() {
    super.initState();
    // Open on the query already being searched, for example one handed over by the palette.
    _text = TextEditingController(text: ref.read(searchControllerProvider).query);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Esc empties the field first; with nothing in it, Esc leaves the field.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (ref.read(searchControllerProvider).active) {
      ref.read(searchControllerProvider.notifier).clear();
    } else {
      node.unfocus();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final controller = ref.read(searchControllerProvider.notifier);
    // The field follows the controller when something else clears or sets the query.
    ref.listen(searchControllerProvider.select((s) => s.query), (_, query) {
      if (_text.text != query) {
        _text.value = TextEditingValue(
          text: query,
          selection: TextSelection.collapsed(offset: query.length),
        );
      }
    });
    final hasText = ref.watch(searchControllerProvider.select((s) => s.query.isNotEmpty));
    return SizedBox(
      height: VesperMetrics.searchHeight,
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: _onKey,
        child: TextField(
          controller: _text,
          focusNode: widget.focusNode ?? ref.watch(searchFocusNodeProvider),
          style: type.label.copyWith(fontWeight: FontWeight.w400),
          cursorColor: VesperColors.accent,
          textInputAction: TextInputAction.search,
          onChanged: controller.setQuery,
          onSubmitted: (_) => unawaited(controller.flush()),
          decoration: InputDecoration(
            hintText: 'Search memories',
            hintStyle: type.label.copyWith(
              fontWeight: FontWeight.w400,
              color: VesperColors.textSecondary,
            ),
            prefixIcon: const Icon(
              VesperIcons.search,
              size: VesperMetrics.iconSmall,
              color: VesperColors.textSecondary,
            ),
            suffixIcon: hasText
                ? Pressable(
                    onTap: controller.clear,
                    semanticLabel: 'Clear search',
                    builder: (context, state) => const Center(
                      widthFactor: 1,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: VesperMetrics.s3),
                        child: Icon(
                          VesperIcons.close,
                          size: VesperMetrics.iconSmall,
                          color: VesperColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                : widget.showShortcut
                ? Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: VesperMetrics.s2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: VesperColors.elevated,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Text(SearchField.shortcutLabel, style: type.caption),
                        ),
                      ),
                    ),
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: VesperMetrics.s2),
          ),
        ),
      ),
    );
  }
}

/// Tablet and desktop top row: the search field and a compact Capture button.
class WideTopBar extends ConsumerWidget {
  const WideTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      const Expanded(child: SearchField()),
      const SizedBox(width: VesperMetrics.s2),
      const FiltersToggle(),
      const SizedBox(width: VesperMetrics.s4),
      CaptureButton(onPressed: ref.read(captureFocusNodeProvider).requestFocus),
    ],
  );
}

/// The three stream tabs. Phones get a muted three-segment pill; wider layouts get
/// hairline-bottom tabs with a 2 dp terracotta underline on the active one.
class StreamTabs extends ConsumerWidget {
  const StreamTabs({required this.pill, super.key});

  final bool pill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(streamTabProvider);
    final controller = ref.read(streamTabProvider.notifier);
    final type = VesperTypography.of(context);

    Widget tab(StreamTab t) {
      final active = t == current;
      final style = type.label.copyWith(
        color: active ? VesperColors.textPrimary : VesperColors.textSecondary,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
      );
      return Pressable(
        onTap: () => controller.select(t),
        selected: active,
        semanticLabel: t.label,
        radius: VesperMetrics.radiusControl,
        builder: (context, state) => pill
            ? AnimatedContainer(
                duration: VesperMetrics.micro,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? VesperColors.canvas : VesperColors.elevated.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
                ),
                child: Text(t.label, style: style),
              )
            : Padding(
                padding: const EdgeInsets.only(right: VesperMetrics.s6),
                child: IntrinsicWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: VesperMetrics.s3),
                        child: Text(t.label, style: style),
                      ),
                      AnimatedContainer(
                        duration: VesperMetrics.micro,
                        height: VesperMetrics.tabUnderline,
                        color: active
                            ? VesperColors.accent
                            : VesperColors.canvas.withValues(alpha: 0),
                      ),
                    ],
                  ),
                ),
              ),
      );
    }

    if (pill) {
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: VesperColors.elevated,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl + 2),
          border: Border.all(color: VesperColors.hairline),
        ),
        child: Row(children: [for (final t in StreamTab.values) Expanded(child: tab(t))]),
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: VesperColors.hairline)),
      ),
      child: Row(children: [for (final t in StreamTab.values) tab(t)]),
    );
  }
}
