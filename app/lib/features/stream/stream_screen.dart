import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../app/providers.dart';
import '../../fx/dock_fade.dart';
import '../../fx/lantern.dart';
import '../../fx/result_rect_registry.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_motion.dart';
import '../../theme/vesper_typography.dart';
import '../capture/capture_widgets.dart';
import '../inspection/inspection_actions.dart';
import '../search/answer_card.dart';
import '../search/search_area.dart';
import '../search/search_controller.dart';
import '../search/search_filters.dart';
import '../search/search_results.dart';
import '../search/search_threads.dart';
import '../serendipity/serendipity_card.dart';
import 'index_card.dart';
import 'lane_header.dart';
import 'quiet_timestamp.dart';
import 'stream_chrome.dart';
import 'stream_providers.dart';
import 'welcome_strip.dart';

/// One row of the stream: a lane header or up to p.columns cards.
sealed class _StreamItem {
  const _StreamItem();
}

class _LaneItem extends _StreamItem {
  const _LaneItem(this.lane, this.count, this.folded);

  final StreamLane lane;
  final int count;
  final bool folded;
}

class _RowItem extends _StreamItem {
  const _RowItem(this.ids);

  final List<String> ids;
}

/// The memory stream: hero, three tabs, the index cards and the capture surface.
///
/// Phones get one column with the capture card at the end. Tablets and desktop get two
/// columns, a search field with a Capture button on top and a quick-capture bar at the
/// end. Cards are built lazily in rows, and cards of one row share a height.
class StreamScreen extends ConsumerStatefulWidget {
  const StreamScreen({super.key});

  @override
  ConsumerState<StreamScreen> createState() => _StreamScreenState();
}

class _StreamScreenState extends ConsumerState<StreamScreen> {
  bool _searchOpen = false;
  bool _autoSelected = false;

  /// Every memory this stream has shown, so a newly kept one can be told from one that was always
  /// here, and the ones whose arrival has already played.
  final _seen = <String>{};
  final _played = <String>{};
  final _arriving = <String>{};
  bool _seeded = false;

  /// A memory kept this long ago or less, and not seen before, settles in.
  static const _arrivalWindow = Duration(seconds: 10);

  /// The width of the stream pane below which it is one column whatever the breakpoint says.
  static const twoColumnWidth = 560.0;

  static const _dockReserve = 76.0;
  static const _barReserve = 100.0;

  /// Notes which memories have just been kept. The first memories this stream shows are the
  /// starting point; after that, one that is new and was kept moments ago is an arrival.
  void _noteArrivals(List<MemoryCard> list, {required bool loading}) {
    final cutoff = clock.now().subtract(_arrivalWindow);
    for (final card in list) {
      if (_seen.add(card.id) && _seeded && card.createdAt.isAfter(cutoff)) _arriving.add(card.id);
    }
    if (!loading) _seeded = true;
  }

  /// The phone's Capture button: put the cursor in the dock, which is always on screen.
  void _jumpToCapture() => ref.read(captureFocusNodeProvider).requestFocus();

  @override
  Widget build(BuildContext context) {
    final bp = Breakpoint.of(context);
    final type = VesperTypography.of(context);
    final cards = ref.watch(visibleCardsProvider);
    final lanes = ref.watch(streamLanesProvider).value ?? const StreamLanes();
    final folded = ref.watch(laneCollapseProvider);
    final tab = ref.watch(streamTabProvider);
    final now = ref.watch(nowProvider);
    final selectedId = ref.watch(selectedCardIdProvider);
    final compact = bp.isCompact;
    // While a search is in use its results take the place of the hero, the tabs and the stream.
    final searching = ref.watch(searchControllerProvider.select((s) => s.active));
    final welcome = ref.watch(welcomeVisibleProvider);
    final gap = compact ? VesperMetrics.cardGapCompact : VesperMetrics.cardGapWide;
    final viewInsets = MediaQuery.paddingOf(context);

    // On desktop the drawer opens on the newest memory once, so the first sight of the
    // stream already shows a memory being read. Esc then closes it for good.
    final list = lanes.ordered;
    _noteArrivals(list, loading: cards.isLoading);
    // Not on a first run: the welcome strip is the first thing to read, and a stranger's
    // opening screen should not look like a note that someone else was reading.
    if (welcome) _autoSelected = true;
    if (bp.hasSidebar && !_autoSelected && selectedId == null && list.isNotEmpty) {
      _autoSelected = true;
      // Prefer the newest permanent memory: a note that is about to fade away is the
      // wrong first thing to read. (The first-run order puts other memories first, so this is
      // the newest by date, not the first on screen.)
      final permanent = list.where((c) => c.expiresAt == null).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final first = permanent.firstOrNull ?? list.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(selectedCardIdProvider.notifier).select(first.id);
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // A 1280x720 laptop: the header gives way so cards and the capture bar share the screen.
        final short = !compact && constraints.maxHeight < 800;
        final quietHero = short && welcome;
        // Two columns need room: beside the drawer a 1024 dp window leaves the stream under 400 dp,
        // where two index cards would be squeezed to a sliver. Then the stream is one column.
        final columns = bp.columns > 1 && constraints.maxWidth < twoColumnWidth ? 1 : bp.columns;
        final edge = compact ? VesperMetrics.s4 : VesperMetrics.s10;
        final side = math.max(edge, (constraints.maxWidth - VesperMetrics.contentMaxWidth) / 2);
        SliverPadding pad(Widget sliver, {double top = 0, double bottom = 0}) =>
            SliverPadding(padding: EdgeInsets.fromLTRB(side, top, side, bottom), sliver: sliver);

        // Lanes first (Expiring, Pinned), each with a header that folds it, then the stream.
        // Every row is a list of card ids, so the grid stays lazy.
        final items = <_StreamItem>[];
        void addRows(List<MemoryCard> group) {
          for (var i = 0; i < group.length; i += columns) {
            items.add(_RowItem([for (final c in group.skip(i).take(columns)) c.id]));
          }
        }

        for (final lane in StreamLane.values) {
          final group = lanes.of(lane);
          if (group.isEmpty) continue;
          final isFolded = folded.contains(lane);
          items.add(_LaneItem(lane, group.length, isFolded));
          if (!isFolded) addRows(group);
        }
        addRows(lanes.rest);
        final scroll = LanternLayer(
          child: CustomScrollView(
            primary: true,
            slivers: [
              pad(
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (compact) ...[
                        CompactTopBar(
                          searchOpen: _searchOpen,
                          onCapture: _jumpToCapture,
                          onToggleSearch: () {
                            setState(() => _searchOpen = !_searchOpen);
                            if (_searchOpen) {
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => ref.read(searchFocusNodeProvider).requestFocus(),
                              );
                            }
                          },
                        ),
                        AnimatedSize(
                          duration: VesperMetrics.standard,
                          curve: VesperMetrics.standardCurve,
                          alignment: Alignment.topCenter,
                          child: (_searchOpen || searching)
                              ? const Padding(
                                  padding: EdgeInsets.only(top: VesperMetrics.s2),
                                  child: Row(
                                    children: [
                                      Expanded(child: SearchField(showShortcut: false)),
                                      SizedBox(width: VesperMetrics.s2),
                                      FiltersToggle(),
                                    ],
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                        const SizedBox(height: VesperMetrics.s5),
                      ] else
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: searching
                                ? VesperMetrics.s4
                                : (short ? VesperMetrics.s5 : VesperMetrics.s10),
                          ),
                          child: const WideTopBar(),
                        ),
                      const SearchArea(),
                      if (searching) const SearchSummaryLine(),
                      if (searching) const AnswerCardSection(),
                      if (!searching) ...[
                        if (quietHero)
                          // The welcome strip speaks first on a short first screen; the
                          // greeting stays for screen readers and returns with the strip gone.
                          Semantics(header: true, label: greetingFor(now))
                        else ...[
                          Semantics(
                            header: true,
                            child: Text(
                              compact ? 'Keep the moments that matter.' : greetingFor(now),
                              style: type.hero,
                            ),
                          ),
                          const SizedBox(height: VesperMetrics.s2),
                          Text(
                            compact
                                ? 'A quiet place for the things you want to remember.'
                                : 'A small archive of the things you chose to keep.',
                            style: type.bodyLarge.copyWith(
                              fontSize: compact ? 14 : 16,
                              color: type.body.color,
                            ),
                          ),
                          SizedBox(
                            height: compact
                                ? VesperMetrics.s5
                                : (short ? VesperMetrics.s5 : VesperMetrics.s8),
                          ),
                        ],
                        // First run only: what this place is, and three things to try.
                        const WelcomeStrip(),
                        StreamTabs(pill: compact),
                        SizedBox(
                          height: compact
                              ? VesperMetrics.s4
                              : (short ? VesperMetrics.s4 : VesperMetrics.s6),
                        ),
                        // Today's old and recent memory, when a pairing exists (spec 04, task
                        // 10). While the welcome strip is up the memories come first.
                        if (!welcome) const SerendipityCard(),
                      ],
                    ],
                  ),
                ),
                top: compact ? viewInsets.top + VesperMetrics.s2 : VesperMetrics.s6,
              ),
              if (searching)
                pad(const SearchResultsSliver())
              else if (list.isEmpty)
                pad(
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: VesperMetrics.s6),
                      child: Text(_emptyLine(tab, cards.isLoading), style: type.body),
                    ),
                  ),
                )
              else
                pad(
                  SliverList.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      if (item is _LaneItem) {
                        return LaneHeader(
                          lane: item.lane,
                          count: item.count,
                          folded: item.folded,
                          onToggle: () => ref.read(laneCollapseProvider.notifier).toggle(item.lane),
                        );
                      }
                      final ids = (item as _RowItem).ids;
                      Widget cardAt(String id) => EntranceFade(
                        key: ValueKey('enter_$id'),
                        play: _arriving.contains(id) && !_played.contains(id),
                        onPlayed: () => _played.add(id),
                        child: IndexCard(
                          key: ValueKey(id),
                          cardId: id,
                          selected: bp.hasSidebar && id == selectedId,
                          fillHeight: columns > 1,
                          onTap: () => ref.read(inspectionActionsProvider).open(context, id),
                        ),
                      );
                      if (columns == 1) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: gap),
                          child: cardAt(ids.single),
                        );
                      }
                      final cells = <Widget>[
                        for (var c = 0; c < columns; c++)
                          Expanded(
                            child: c < ids.length ? cardAt(ids[c]) : const SizedBox.shrink(),
                          ),
                      ];
                      return Padding(
                        padding: EdgeInsets.only(bottom: gap),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < cells.length; i++) ...[
                                if (i > 0) SizedBox(width: gap),
                                cells[i],
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              pad(
                SliverToBoxAdapter(
                  child: compact ? const Center(child: PrivacyLine()) : const SizedBox.shrink(),
                ),
                // Room for the docked capture surface (and, on phones, the bottom bar).
                bottom: compact
                    ? viewInsets.bottom + 96 + _dockReserve
                    : VesperMetrics.s10 + _barReserve,
              ),
            ],
          ),
        );

        // The capture surface is docked to the stream, not scrolled with it (Requirement
        // 1.2): a dock above the bottom bar on phones, a bar at the bottom of the pane
        // on wider layouts.
        // A solid canvas band sits behind the surface so cards scroll under it cleanly
        // instead of showing around its edges.
        return Stack(
          children: [
            // The Astral Threads pass behind the cards, and the Planchette rests on them (spec 04).
            if (searching) const Positioned.fill(child: SearchThreadsLayer()),
            Positioned.fill(
              child: NotificationListener<ScrollNotification>(
                onNotification: (_) {
                  if (searching) ref.read(resultRectRegistryProvider).nudge();
                  return false;
                },
                child: scroll,
              ),
            ),
            if (searching) const Positioned.fill(child: SearchPlanchetteLayer()),
            Positioned(
              left: 0,
              right: 0,
              bottom: compact ? viewInsets.bottom : 0,
              // The dock repaints on its own (a waveform moving, a cursor blinking), not with the list.
              child: RepaintBoundary(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Cards dissolve into the canvas above the dock instead of being cut off.
                    const DockFade(),
                    ColoredBox(
                      color: VesperColors.canvas,
                      child: Padding(
                        padding: compact
                            ? const EdgeInsets.fromLTRB(
                                VesperMetrics.s3,
                                0,
                                VesperMetrics.s3,
                                VesperMetrics.s2,
                              )
                            : EdgeInsets.fromLTRB(side, 0, side, VesperMetrics.s6),
                        child: CaptureSurface(dock: compact || columns == 1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _emptyLine(StreamTab tab, bool loading) {
    if (loading) return '';
    return switch (tab) {
      StreamTab.today => 'Nothing kept yet today. Write a memory below.',
      StreamTab.all => 'Your memories will gather here. Write the first one below.',
      StreamTab.pinned => 'Pin a memory to keep it close to the surface.',
    };
  }
}
