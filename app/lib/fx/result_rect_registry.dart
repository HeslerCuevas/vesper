import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where the search result cards are on screen, for the Planchette and the Astral Threads
/// (spec 04, task 4.1).
///
/// Every result card on screen registers its render box under its card id. The overlays ask for
/// a card's rectangle while they paint, so a scrolling list needs no bookkeeping: they repaint
/// when [nudge] or a change of the registry tells them the cards may have moved. A card that
/// scrolled out of the lazy list has left the render tree, so its box has detached and it has
/// no rectangle.
///
/// The registry holds render boxes, not widget keys, on purpose: Flutter unmounts removed
/// elements only after painting, so a key could still point at an element that is already gone
/// while the overlays paint.
class ResultRectRegistry extends ChangeNotifier {
  final Map<String, RenderBox> _boxes = {};
  bool _notifyQueued = false;
  bool _disposed = false;

  /// The registered card ids, in no particular order.
  Iterable<String> get ids => _boxes.keys;

  bool contains(String cardId) => _boxes.containsKey(cardId);

  /// The render box of [cardId] while it is on screen and laid out, else null.
  RenderBox? boxOf(String cardId) {
    final box = _boxes[cardId];
    return box != null && box.attached && box.hasSize ? box : null;
  }

  void register(String cardId, RenderBox box) {
    if (identical(_boxes[cardId], box)) return;
    _boxes[cardId] = box;
    _queueNotify();
  }

  /// Forgets [cardId], unless a newer box already took its place.
  void unregister(String cardId, RenderBox box) {
    if (!identical(_boxes[cardId], box)) return;
    _boxes.remove(cardId);
    _queueNotify();
  }

  /// The cards may have moved (the list scrolled): repaint the overlays now.
  void nudge() {
    if (!_disposed) notifyListeners();
  }

  /// The rectangle of [cardId] in the coordinates of [overlay], or null when the card is not
  /// on screen. Call it while painting, after layout.
  Rect? rectOf(String cardId, RenderObject? overlay) {
    final box = _boxes[cardId];
    if (box == null || !box.attached || !box.hasSize) return null;
    if (overlay is! RenderBox || !overlay.attached || !overlay.hasSize) return null;
    final topLeft = overlay.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  // Cards register while the tree builds, when listeners must not rebuild: tell them after
  // the frame.
  void _queueNotify() {
    if (_notifyQueued || _disposed) return;
    _notifyQueued = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _notifyQueued = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

final resultRectRegistryProvider = Provider<ResultRectRegistry>((ref) {
  final registry = ResultRectRegistry();
  ref.onDispose(registry.dispose);
  return registry;
});

/// Registers its child as the on-screen rectangle of the result card [cardId]. It adds nothing
/// to the layout or the paint: it is the child's own box.
class ResultSlot extends ConsumerWidget {
  const ResultSlot({required this.cardId, required this.child, super.key});

  final String cardId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _SlotWidget(registry: ref.watch(resultRectRegistryProvider), cardId: cardId, child: child);
}

class _SlotWidget extends SingleChildRenderObjectWidget {
  const _SlotWidget({required this.registry, required this.cardId, required super.child});

  final ResultRectRegistry registry;
  final String cardId;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSlot(registry: registry, cardId: cardId);

  @override
  void updateRenderObject(BuildContext context, _RenderSlot renderObject) {
    renderObject
      ..registry = registry
      ..cardId = cardId;
  }
}

class _RenderSlot extends RenderProxyBox {
  _RenderSlot({required this._registry, required this._cardId});

  ResultRectRegistry _registry;
  String _cardId;

  set registry(ResultRectRegistry value) {
    if (identical(value, _registry)) return;
    if (attached) _registry.unregister(_cardId, this);
    _registry = value;
    if (attached) _registry.register(_cardId, this);
  }

  set cardId(String value) {
    if (value == _cardId) return;
    if (attached) _registry.unregister(_cardId, this);
    _cardId = value;
    if (attached) _registry.register(_cardId, this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _registry.register(_cardId, this);
  }

  @override
  void detach() {
    _registry.unregister(_cardId, this);
    super.detach();
  }
}
