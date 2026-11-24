import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vesper/features/capture/capture_services.dart';
import 'package:vesper/features/capture/context_stamper.dart';
import 'package:vesper/features/capture/recorder_service.dart';
import 'package:vesper/features/capture/web_input_bridge.dart';

class FakeRecorder implements RecorderService {
  bool permission = true;
  bool started = false;
  bool cancelled = false;
  RecordedAudio? result;
  final amps = StreamController<double>.broadcast();

  @override
  Future<bool> ensurePermission() async => permission;

  @override
  Future<void> start() async => started = true;

  @override
  Stream<double> get amplitudes => amps.stream;

  @override
  Future<RecordedAudio?> stop() async {
    started = false;
    return result;
  }

  @override
  Future<void> cancel() async {
    started = false;
    cancelled = true;
  }

  @override
  Future<void> dispose() async => amps.close();
}

class FakeHaptics implements Haptics {
  final events = <String>[];

  @override
  void recordingStarted() => events.add('start');

  @override
  void sent() => events.add('sent');

  @override
  void cancelled() => events.add('cancelled');
}

class FakePicker implements FilePickerService {
  List<PickedFile> files = const [];

  @override
  Future<List<PickedFile>> pick() async => files;
}

/// A stamper that never finishes: submit must not wait for it.
class HangingStamper extends ContextStamper {
  HangingStamper() : super(position: _NoPosition(), api: _NoApi(), patch: (_, _) async {});

  final stamped = <String>[];
  final never = Completer<bool>();

  @override
  Future<bool> stamp(String cardId) {
    stamped.add(cardId);
    return never.future;
  }
}

class _NoPosition implements PositionProvider {
  @override
  Future<ApproxPosition?> current({required Duration timeout}) async => null;
}

class _NoApi implements ContextApi {
  @override
  Future<ContextLookup?> lookup(ApproxPosition position) async => null;
}

/// A browser bridge a test can push files through.
class FakeBridge implements WebInputBridge {
  final _dragging = ValueNotifier<bool>(false);
  void Function(List<PickedFile> files)? onFiles;
  bool attached = false;

  @override
  ValueListenable<bool> get dragging => _dragging;

  set isDragging(bool value) => _dragging.value = value;

  @override
  void attach(void Function(List<PickedFile> files) onFiles) {
    this.onFiles = onFiles;
    attached = true;
  }

  @override
  void detach() {
    onFiles = null;
    attached = false;
  }
}
