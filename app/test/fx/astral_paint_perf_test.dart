import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vesper/features/astral/astral_camera.dart';
import 'package:vesper/features/astral/astral_scene.dart';
import 'package:vesper/fx/astral_sea_painter.dart';
import 'package:vesper_core/vesper_core.dart';

import '../support/card_factory.dart';

/// Spec 04, task 9.4: the CPU side of the frame budget for 1,000 stars. The frame rate itself is
/// measured in a browser (`docs/evidence/phase4-stage3/PERF.md`); this keeps the painter from
/// regressing into redoing its cached layers every frame.
void main() {
  final now = DateTime.utc(2026, 11, 30, 12);

  AstralScene thousand() {
    final random = math.Random(3);
    final cards = <String, MemoryCard>{};
    final nodes = <AstralNodeInput>[];
    for (var i = 0; i < 1000; i++) {
      final id = 'n${i.toString().padLeft(4, '0')}';
      cards[id] = makeCard(
        id,
        createdAt: now.subtract(Duration(days: i % 200)),
        headline: 'Memory $i',
      );
      nodes.add(
        AstralNodeInput(
          id: id,
          vector: Float32List.fromList([for (var d = 0; d < 24; d++) random.nextDouble() - 0.5]),
          tags: ['t${i % 9}'],
        ),
      );
    }
    final edges = [
      for (var i = 0; i < 2000; i++)
        AstralEdge(
          'n${(i * 7 % 1000).toString().padLeft(4, '0')}',
          'n${((i * 13 + 5) % 1000).toString().padLeft(4, '0')}',
        ),
    ];
    return AstralScene.build(
      layout: AstralLayout.compute(AstralLayoutInput(nodes: nodes)),
      cards: cards,
      threads: edges,
      people: const [],
      now: now,
    );
  }

  test('1,000 stars: panning and zooming never redraw the cached layer more than a few times', () {
    final scene = thousand();
    expect(scene.length, 1000);
    final camera = AstralCamera()..attachViewport(const Size(1280, 720));
    camera.fit(scene.bounds);
    final cache = AstralPaintCache();
    addTearDown(cache.dispose);
    final painter = AstralSeaPainter(
      scene: scene,
      camera: camera,
      cache: cache,
      labelStyle: const TextStyle(fontSize: 14),
      countStyle: const TextStyle(fontSize: 12),
      captionStyle: const TextStyle(fontSize: 12),
      sealStyle: const TextStyle(fontSize: 12),
    );

    final times = <double>[];
    final watch = Stopwatch();
    // Two seconds at 60 fps: a circular drag, and a zoom in and out across half an octave.
    for (var frame = 0; frame < 120; frame++) {
      final t = frame / 60;
      camera.jumpTo(
        x: scene.bounds.$1 + 200 + math.cos(t * 3) * 120,
        y: scene.bounds.$2 + 200 + math.sin(t * 3) * 120,
        scale: camera.scale * (frame < 60 ? 1.003 : 0.997),
      );
      final recorder = ui.PictureRecorder();
      watch
        ..reset()
        ..start();
      painter.paint(Canvas(recorder), const Size(1280, 720));
      watch.stop();
      recorder.endRecording().dispose();
      times.add(watch.elapsedMicroseconds / 1000);
    }
    times.sort();
    final median = times[times.length ~/ 2];
    final p95 = times[(times.length * 0.95).floor()];
    // ignore: avoid_print
    print(
      'astral paint, 1,000 stars: median ${median.toStringAsFixed(2)} ms, '
      'p95 ${p95.toStringAsFixed(2)} ms, static layer recorded ${cache.staticRecordings} times',
    );
    // The zoom crosses about one bucket, so the layer is recorded a handful of times, not 120.
    expect(cache.staticRecordings, lessThanOrEqualTo(4));
    // Recording the commands of a frame takes a small part of the 16.7 ms budget.
    expect(median, lessThan(8));
  });
}
