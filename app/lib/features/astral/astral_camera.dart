import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart' show ChangeNotifier;

/// Where a camera move ends: the map point in the middle of the view, and the zoom.
typedef AstralCameraTarget = ({double x, double y, double scale});

/// The pan and zoom of the Astral Sea (spec 04, task 9.2).
///
/// The camera looks at map point ([centerX], [centerY]) with [scale] screen pixels per map unit.
/// It is a plain [ChangeNotifier] the painter listens to, so panning repaints the one painter and
/// rebuilds no widget.
///
/// Zoom stays between [minZoom] and [maxZoom]. The one exception is a map too big to fit at
/// [minZoom]: its lowest zoom is the one that shows everything, so "Fit" always works. Panning is
/// held inside the box set with [setPanBounds] plus [panPadding] px, so nobody can scroll off
/// into empty space.
class AstralCamera extends ChangeNotifier {
  AstralCamera({this.minScale = minZoom, this.maxScale = maxZoom});

  /// The widest view allowed (unless the whole map needs more, see above).
  static const double minZoom = 0.85;

  /// The closest view allowed.
  static const double maxZoom = 2.2;

  /// How far past the edge of the active constellations the view may reach, in screen pixels.
  static const double panPadding = 80;

  double minScale;
  final double maxScale;

  double _cx = 0;
  double _cy = 0;
  double _scale = 1;
  Size _viewport = Size.zero;

  Rect? _panBounds;
  double _topClear = 0;
  double _bottomClear = 0;

  double get centerX => _cx;
  double get centerY => _cy;
  double get scale => _scale;
  Size get viewport => _viewport;

  /// The box the view is held to (before the padding), or null for no limit.
  Rect? get panBounds => _panBounds;

  /// The map rectangle in view.
  Rect get visible {
    if (_viewport.isEmpty) return Rect.zero;
    final halfW = _viewport.width / 2 / _scale;
    final halfH = _viewport.height / 2 / _scale;
    return Rect.fromLTRB(_cx - halfW, _cy - halfH, _cx + halfW, _cy + halfH);
  }

  /// The screen position of a map point.
  Offset toScreen(double x, double y) =>
      Offset((x - _cx) * _scale + _viewport.width / 2, (y - _cy) * _scale + _viewport.height / 2);

  /// The map point under a screen position.
  Offset toMap(Offset screen) => Offset(
    (screen.dx - _viewport.width / 2) / _scale + _cx,
    (screen.dy - _viewport.height / 2) / _scale + _cy,
  );

  /// Records the size of the view without telling listeners, for use while painting.
  void attachViewport(Size size) => _viewport = size;

  /// Tells the camera how big the view is. Does not move the camera.
  void resize(Size size) {
    if (size == _viewport) return;
    _viewport = size;
    notifyListeners();
  }

  // ---------------------------------------------------------------- limits

  /// Holds the view inside [bounds] (map units, minX..maxX by minY..maxY) plus [panPadding] px.
  /// [top] and [bottom] are screen pixels more kept for the header fade and the bottom bar, which
  /// are not empty space. Null lifts the limit. The camera moves in if it is outside.
  void setPanBounds(Rect? bounds, {double top = 0, double bottom = 0}) {
    _panBounds = bounds;
    _topClear = top;
    _bottomClear = bottom;
    final moved = _clamped(_cx, _cy, _scale);
    if (moved.dx != _cx || moved.dy != _cy) {
      _cx = moved.dx;
      _cy = moved.dy;
      notifyListeners();
    }
  }

  Offset _clamped(double cx, double cy, double scale) {
    final b = _panBounds;
    if (b == null || _viewport.isEmpty) return Offset(cx, cy);
    final halfW = _viewport.width / 2 / scale;
    final halfH = _viewport.height / 2 / scale;
    final left = b.left - panPadding / scale;
    final right = b.right + panPadding / scale;
    final top = b.top - (panPadding + _topClear) / scale;
    final bottom = b.bottom + (panPadding + _bottomClear) / scale;
    // A view wider than the allowed box is centred on it; a smaller one stays inside it.
    double axis(double c, double half, double lo, double hi) =>
        hi - lo <= 2 * half ? (lo + hi) / 2 : c.clamp(lo + half, hi - half);
    return Offset(axis(cx, halfW, left, right), axis(cy, halfH, top, bottom));
  }

  // ---------------------------------------------------------------- moves

  /// Puts the camera at an exact place, clamped to the allowed zoom and the pan bounds.
  void jumpTo({double? x, double? y, double? scale}) {
    final s = (scale ?? _scale).clamp(minScale, maxScale);
    final moved = _clamped(x ?? _cx, y ?? _cy, s);
    if (moved.dx == _cx && moved.dy == _cy && s == _scale) return;
    _cx = moved.dx;
    _cy = moved.dy;
    _scale = s;
    notifyListeners();
  }

  /// Moves the picture by [delta] screen pixels (a drag moves the map with the finger).
  void panByScreen(Offset delta) => jumpTo(x: _cx - delta.dx / _scale, y: _cy - delta.dy / _scale);

  /// Zooms by [factor] keeping the map point under [focal] (a screen position) where it is, as far
  /// as the pan bounds allow.
  void zoomAt(Offset focal, double factor) {
    final before = toMap(focal);
    final s = (_scale * factor).clamp(minScale, maxScale);
    if (s == _scale) return;
    // The point that was under the focal position stays under it.
    final moved = _clamped(
      before.dx - (focal.dx - _viewport.width / 2) / s,
      before.dy - (focal.dy - _viewport.height / 2) / s,
      s,
    );
    _scale = s;
    _cx = moved.dx;
    _cy = moved.dy;
    notifyListeners();
  }

  /// Zooms about the middle of the view.
  void zoomBy(double factor) => zoomAt(Offset(_viewport.width / 2, _viewport.height / 2), factor);

  // ---------------------------------------------------------------- fitting

  /// The scale at which map [bounds] (minX, minY, maxX, maxY) fit the view with [margin] pixels
  /// around, and [top] and [bottom] more pixels kept clear above and below (the header fade,
  /// the phone's tab bar).
  double scaleToFit(
    (double, double, double, double) bounds, {
    double margin = 48,
    double top = 0,
    double bottom = 0,
  }) {
    final w = math.max(1.0, bounds.$3 - bounds.$1);
    final h = math.max(1.0, bounds.$4 - bounds.$2);
    final sx = (_viewport.width - margin * 2) / w;
    final sy = (_viewport.height - margin * 2 - top - bottom) / h;
    return math.max(0.01, math.min(sx, sy));
  }

  /// Where the camera should be to show [bounds] centred in the part of the view left between
  /// [top] and [bottom] clearance. The zoom is held between the limits unless [wholeMap] is set,
  /// which is for the box that holds everything: it may go below [minZoom] to fit, and then
  /// becomes the lowest zoom.
  AstralCameraTarget targetFor(
    (double, double, double, double) bounds, {
    double top = 0,
    double bottom = 0,
    double margin = 48,
    bool wholeMap = false,
  }) {
    final fitScale = math.min(
      scaleToFit(bounds, margin: margin, top: top, bottom: bottom),
      maxScale,
    );
    if (wholeMap) minScale = math.min(minZoom, fitScale);
    final s = fitScale.clamp(minScale, maxScale);
    // The centre of the clear band sits (top - bottom) / 2 below the middle of the view.
    return (
      x: (bounds.$1 + bounds.$3) / 2,
      y: (bounds.$2 + bounds.$4) / 2 - (top - bottom) / 2 / s,
      scale: s,
    );
  }

  /// Shows all of [bounds] at once, centred between the [top] and [bottom] clearance, and holds
  /// the view to it from then on.
  void fit((double, double, double, double) bounds, {double top = 0, double bottom = 0}) {
    if (_viewport.isEmpty) return;
    final target = targetFor(bounds, top: top, bottom: bottom, wholeMap: true);
    setPanBounds(
      Rect.fromLTRB(bounds.$1, bounds.$2, bounds.$3, bounds.$4),
      top: top,
      bottom: bottom,
    );
    jumpTo(x: target.x, y: target.y, scale: target.scale);
  }
}
