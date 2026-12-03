import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../theme/vesper_motion.dart';

/// Holds the branches of the shell like an indexed stack, and fades the section that is shown in
/// over 200 ms when the section changes. Every branch keeps its state; only the one on screen is
/// built to run, painted and animated. With reduced motion the new section is simply there.
class SectionFader extends StatefulWidget {
  const SectionFader({required this.currentIndex, required this.children, super.key});

  final int currentIndex;
  final List<Widget> children;

  @override
  State<SectionFader> createState() => _SectionFaderState();
}

class _SectionFaderState extends State<SectionFader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: VesperMotion.fade,
    value: 1,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: VesperMotion.out,
  );

  @override
  void didUpdateWidget(SectionFader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    if (VesperMotion.reducedOf(context)) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: widget.currentIndex,
    children: [
      for (var i = 0; i < widget.children.length; i++)
        Offstage(
          offstage: i != widget.currentIndex,
          child: TickerMode(
            enabled: i == widget.currentIndex,
            // The same widget for every branch, so none loses its state when the section changes.
            child: FadeTransition(
              opacity: i == widget.currentIndex
                  ? _opacity
                  : const AlwaysStoppedAnimation<double>(1),
              child: widget.children[i],
            ),
          ),
        ),
    ],
  );
}
