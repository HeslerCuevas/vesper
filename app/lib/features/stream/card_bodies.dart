import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

import '../../app/breakpoints.dart';
import '../../fx/mist_text.dart';
import '../../theme/pressable.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_icons.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../playback/audio_player_service.dart';
import '../playback/evp_player.dart';
import '../playback/peaks_providers.dart';
import 'card_text.dart';
import 'card_view_model.dart';
import 'media_providers.dart';

// The bodies an Index Card can carry (spec 03, task 1.2). Each one is calm: no badges, no
// chips, no colors beyond the palette. They take the card's `prominence` so decay fades
// their text the same way it fades the title.

/// The first three rows of a comparison table, as quiet text between hairline rules.
class CardTablePreview extends StatelessWidget {
  const CardTablePreview({required this.preview, required this.prominence, super.key});

  final TablePreview preview;
  final double prominence;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final head = mistedStyle(
      type.body.copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: VesperColors.textStrong),
      TextRole.primary,
      prominence,
    );
    final cell = mistedStyle(type.body.copyWith(fontSize: 13), TextRole.secondary, prominence);
    const rule = BorderSide(color: VesperColors.hairline);

    Widget text(String value, TextStyle style) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 6, VesperMetrics.s3, 6),
      child: Text(value, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    return Semantics(
      container: true,
      label:
          'Comparison table, ${preview.rows.length + preview.hiddenRows} rows by '
          '${preview.headers.length} columns',
      excludeSemantics: true,
      child: Table(
        border: const TableBorder(top: rule, bottom: rule, horizontalInside: rule),
        children: [
          TableRow(children: [for (final h in preview.headers) text(h, head)]),
          for (final row in preview.rows)
            TableRow(
              children: [
                for (var i = 0; i < preview.headers.length; i++)
                  text(i < row.length ? row[i] : '', cell),
              ],
            ),
        ],
      ),
    );
  }
}

/// A thumbnail of the first image, 16:10 on phones and 4:3 in the grid. A missing original
/// shows a quiet placeholder and never an error (spec 03, error handling).
class CardImageThumbnail extends ConsumerWidget {
  const CardImageThumbnail({required this.mediaId, required this.prominence, super.key});

  final String mediaId;
  final double prominence;

  /// The grid uses 4:3, phones 16:10.
  static double aspectFor({required bool compact}) => compact ? 16 / 10 : 4 / 3;

  /// A color matrix that keeps [saturation] of the picture's color. Mist takes a little of
  /// it away as a card ages (never more than half).
  static ColorFilter desaturate(double saturation) {
    final s = saturation.clamp(0.0, 1.0);
    final r = 0.2126 * (1 - s);
    final g = 0.7152 * (1 - s);
    final b = 0.0722 * (1 - s);
    // dart format off
    return ColorFilter.matrix(<double>[
      r + s, g, b, 0, 0,
      r, g + s, b, 0, 0,
      r, g, b + s, 0, 0,
      0, 0, 0, 1, 0,
    ]);
    // dart format on
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = Breakpoint.of(context).isCompact;
    final bytes = ref.watch(mediaBytesProvider(mediaId));
    final saturation = 1 - 0.5 * Decay.mistIntensity(prominence);
    return Semantics(
      image: true,
      label: 'Picture',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
        child: AspectRatio(
          aspectRatio: aspectFor(compact: compact),
          child: bytes.when(
            data: (data) => ColorFiltered(
              colorFilter: desaturate(saturation),
              child: Image.memory(
                data,
                fit: BoxFit.cover,
                cacheWidth: 720,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) => const OriginalUnavailable(),
              ),
            ),
            loading: () => const ColoredBox(color: VesperColors.elevated),
            error: (error, stack) => const OriginalUnavailable(),
          ),
        ),
      ),
    );
  }
}

/// What stands in for an original that is corrupt or gone. The raw text stays readable.
class OriginalUnavailable extends StatelessWidget {
  const OriginalUnavailable({super.key});

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return ColoredBox(
      color: VesperColors.elevated,
      child: Center(child: Text('Original unavailable', style: type.caption)),
    );
  }
}

/// A link's favicon and domain. The favicon is shown only when the digestion archived one
/// and it loads; otherwise a quiet link icon stands in.
class CardLinkHeader extends StatelessWidget {
  const CardLinkHeader({
    required this.link,
    required this.headline,
    required this.prominence,
    super.key,
  });

  final CardLink link;

  /// The card's own title, so the archived page title is shown only when it adds something.
  final String headline;
  final double prominence;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final muted = mistedColor(VesperColors.textSecondary, TextRole.secondary, prominence);
    final title = link.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            LinkFavicon(url: link.faviconUrl, color: muted),
            const SizedBox(width: VesperMetrics.s2),
            Flexible(
              child: Text(
                link.domain,
                style: mistedStyle(type.caption, TextRole.secondary, prominence),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (title != null && title != headline) ...[
          const SizedBox(height: VesperMetrics.s1),
          Text(
            title,
            style: mistedStyle(type.body, TextRole.secondary, prominence),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

/// A 16 dp favicon with the link icon as its fallback (no address, still loading, or it
/// failed to load).
class LinkFavicon extends StatelessWidget {
  const LinkFavicon({required this.url, required this.color, this.size = 16, super.key});

  final String? url;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(VesperIcons.link, size: size, color: color);
    final address = url;
    if (address == null || !address.startsWith('https://')) return fallback;
    return SizedBox.square(
      dimension: size,
      child: Image.network(
        address,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stack) => fallback,
        loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
      ),
    );
  }
}

/// The compact EVP on a voice card: a play control and the warm-stone waveform, filled in
/// as it plays. Tapping the waveform plays from that point. One player is shared, so
/// starting another clip stops this one.
class MiniEvp extends ConsumerWidget {
  const MiniEvp({required this.cardId, required this.voice, required this.prominence, super.key});

  final String cardId;
  final VoicePreview voice;
  final double prominence;

  static const double height = 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = VesperTypography.of(context);
    final playing = ref.watch(audioPlayerProvider.select((s) => s.isPlaying(cardId)));
    final progress = ref.watch(audioPlayerProvider.select((s) => s.progressOf(cardId)));
    final peaks = ref.watch(cardPeaksProvider(cardId));
    final length = voice.lengthSec;

    Future<void> withCard(Future<void> Function(MemoryCard card) action) async {
      final card = ref.read(cardByIdProvider(cardId));
      if (card != null) await action(card);
    }

    return SizedBox(
      height: height,
      child: Row(
        children: [
          if (voice.playable)
            _PlayButton(
              playing: playing,
              onTap: () => withCard(ref.read(audioPlayerProvider.notifier).toggle),
            )
          else
            Icon(
              VesperIcons.voice,
              size: VesperMetrics.iconSmall,
              color: mistedColor(VesperColors.textSecondary, TextRole.secondary, prominence),
            ),
          const SizedBox(width: VesperMetrics.s3),
          Expanded(
            child: EvpWaveformView(
              peaks: peaks,
              progress: progress,
              height: 28,
              onSeek: voice.playable
                  ? (fraction) => withCard(
                      (card) => ref.read(audioPlayerProvider.notifier).seekFraction(card, fraction),
                    )
                  : (_) {},
            ),
          ),
          if (length != null && length > 0) ...[
            const SizedBox(width: VesperMetrics.s3),
            Text(
              clockLabel(length),
              style: mistedStyle(type.caption, TextRole.secondary, prominence),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.onTap});

  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    radius: VesperMetrics.iconButton,
    semanticLabel: playing ? 'Pause voice note' : 'Play voice note',
    builder: (context, state) => AnimatedContainer(
      duration: VesperMetrics.micro,
      width: VesperMetrics.iconButton,
      height: VesperMetrics.iconButton,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state.hovered ? VesperColors.canvas : null,
        border: Border.all(color: VesperColors.hairline),
      ),
      child: Icon(
        playing ? VesperIcons.pause : VesperIcons.play,
        size: VesperMetrics.iconSmall,
        color: VesperColors.textPrimary,
      ),
    ),
  );
}

/// `0:42` for 42 seconds, `1:05` for 65.
String clockLabel(double seconds) {
  final s = seconds.round().clamp(0, 359999);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
