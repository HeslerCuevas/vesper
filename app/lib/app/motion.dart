import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/vesper_motion.dart';
import 'providers.dart';

/// How much the haunting may move (REQ-POL-03). Every effect reads this one value.
enum MotionPolicy {
  /// Mist drift, ember breathing, glides and particles run.
  full,

  /// Static equivalents: a still mist tint, a fixed ember wash, no glides, no
  /// particles. Every functional state stays visible.
  reduced;

  bool get isReduced => this == reduced;
}

/// Whether the platform asks for reduced motion (`prefers-reduced-motion` on the web).
class PlatformReducedMotion extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool value}) {
    if (state != value) state = value;
  }
}

final platformReducedMotionProvider = NotifierProvider<PlatformReducedMotion, bool>(
  PlatformReducedMotion.new,
);

/// Platform preference or the in-app toggle, whichever asks for less motion.
final motionPolicyProvider = Provider<MotionPolicy>((ref) {
  final user = ref.watch(settingsProvider.select((s) => s.reducedMotion));
  final platform = ref.watch(platformReducedMotionProvider);
  return (user || platform) ? MotionPolicy.reduced : MotionPolicy.full;
});

/// Feeds `MediaQuery.disableAnimations` into [platformReducedMotionProvider].
class PlatformMotionBridge extends ConsumerStatefulWidget {
  const PlatformMotionBridge({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PlatformMotionBridge> createState() => _PlatformMotionBridgeState();
}

class _PlatformMotionBridgeState extends ConsumerState<PlatformMotionBridge> {
  bool? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce == _last) return;
    _last = reduce;
    // Providers must not change while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(platformReducedMotionProvider.notifier).set(value: reduce);
    });
  }

  @override
  Widget build(BuildContext context) =>
      VesperMotionScope(reduced: ref.watch(motionPolicyProvider).isReduced, child: widget.child);
}
