import 'package:flutter/foundation.dart';

import 'capture_services.dart';
import 'web_input_bridge.dart';

/// No browser here (mobile, desktop and VM tests): nothing to listen to.
class NoopWebInputBridge implements WebInputBridge {
  final _dragging = ValueNotifier<bool>(false);

  @override
  ValueListenable<bool> get dragging => _dragging;

  @override
  void attach(void Function(List<PickedFile> files) onFiles) {}

  @override
  void detach() {}
}

WebInputBridge createWebInputBridge() => NoopWebInputBridge();
