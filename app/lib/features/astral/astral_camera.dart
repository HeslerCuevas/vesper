import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart' show ChangeNotifier;

/// The pan and zoom of the Astral Sea (spec 04, task 9.2).
///
/// The camera looks at map point ([centerX], [centerY]) with [scale] screen pixels per map unit.
/// It is a plain [ChangeNotifier] the painter listens to, so panning repaints the one painter and
/// rebuilds no widget.
class AstralCamera extends ChangeNotifier {
  AstralCamera({this.minScale = 0.05, this.maxScale = 8});

  double minScale;
  final double maxScale;

  double _cx = 0;
  double _cy = 0;
  double _scale = 1;
  Size _viewport = Size.zero;

  double get centerX => _cx;
  double get centerY => _cy;
  double get scale => _scale;
  Size get viewport => _viewport;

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

  /// Puts the camera at an exact place, clamped to the allowed zoom.
  void jumpTo({double? x, double? y, double? scale}) {
    final s = (scale ?? _scale).clamp(minScale, maxScale);
    final nx = x ?? _cx;
    final ny = y ?? _cy;
    if (nx == _cx && ny == _cy && s == _scale) return;
    _cx = nx;
    _cy = ny;
    _scale = s;
    notifyListeners();
  }

  /// Moves the picture by [delta] screen pixels (a drag moves the map with the finger).
  void panByScreen(Offset delta) => jumpTo(x: _cx - delta.dx / _scale, y: _cy - delta.dy / _scale);

  /// Zooms by [factor] keeping the map point under [focal] (a screen position) where it is.
  void zoomAt(Offset focal, double factor) {
    final before = toMap(focal);
    final s = (_scale * factor).clamp(minScale, maxScale);
    if (s == _scale) return;
    _scale = s;
    // The point that was under the focal position stays under it.
    _cx = before.dx - (focal.dx - _viewport.width / 2) / _scale;
    _cy = before.dy - (focal.dy - _viewport.height / 2) / _scale;
    notifyListeners();
  }

  /// Zooms about the middle of the view.
  void zoomBy(double factor) => zoomAt(Offset(_viewport.width / 2, _viewport.height / 2), factor);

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

  /// Shows all of [bounds], centred in the part of the view left between [top] and [bottom]
  /// clearance, so no star lands under the top fade or behind the bottom bar. Also lets the user
  /// zoom out a little further than that.
  void fit((double, double, double, double) bounds, {double top = 0, double bottom = 0}) {
    if (_viewport.isEmpty) return;
    final fitScale = math.min(scaleToFit(bounds, top: top, bottom: bottom), maxScale);
    minScale = math.max(0.01, fitScale * 0.5);
    // The centre of the clear band sits (top - bottom) / 2 below the middle of the view.
    jumpTo(
      x: (bounds.$1 + bounds.$3) / 2,
      y: (bounds.$2 + bounds.$4) / 2 - (top - bottom) / 2 / fitScale,
      scale: fitScale,
    );
  }
}
