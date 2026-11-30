import 'dart:ui' as ui;

import '../services/vesper_log.dart';

/// Loads a compiled fragment program.
typedef ProgramLoader = Future<ui.FragmentProgram> Function(String asset);

/// Loads each fragment program once and hands out ONE shared [ui.FragmentShader] per
/// program (spec 01 Requirement 8.2 and the approved shader resolution).
///
/// A card never owns a shader. The painter sets the uniforms of the shared instance
/// right before each card's draw call, so 200 cards cost one shader, not 200.
///
/// When a program fails to load or compile, [shader] returns `null` and painters use
/// their non-shader fallback. The failure is logged once.
class ShaderCache {
  ShaderCache({ProgramLoader? loader, void Function(String message)? log})
    : _loader = loader ?? ui.FragmentProgram.fromAsset,
      _log = log ?? vesperLog;

  final ProgramLoader _loader;
  final void Function(String message) _log;

  final Map<String, ui.FragmentShader> _shaders = {};
  final Set<String> _failed = {};
  final Map<String, Future<void>> _loading = {};

  /// Loads [asset] if it has not been loaded yet. Never throws.
  Future<void> preload(String asset) => _loading.putIfAbsent(asset, () async {
    try {
      final program = await _loader(asset);
      _shaders[asset] = program.fragmentShader();
    } on Object catch (error) {
      _failed.add(asset);
      _log('Shader "$asset" unavailable, using the fallback painter: $error');
    }
  });

  /// The shared shader of [asset], or `null` while loading or after a failure.
  ui.FragmentShader? shader(String asset) => _shaders[asset];

  bool hasFailed(String asset) => _failed.contains(asset);

  bool isReady(String asset) => _shaders.containsKey(asset);

  void dispose() {
    for (final shader in _shaders.values) {
      shader.dispose();
    }
    _shaders.clear();
  }
}

/// Asset paths of the app's shaders.
abstract final class VesperShaders {
  static const mist = 'shaders/mist.frag';
  static const ash = 'shaders/ash.frag';
}
