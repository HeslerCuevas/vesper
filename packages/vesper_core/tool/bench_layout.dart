// A quick timing of the Astral Sea layout on 1,000 memories. Not part of the test suite.
//
//     cd packages/vesper_core
//     dart run tool/bench_layout.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:vesper_core/vesper_core.dart';

void main() {
  const words = [
    'harbor',
    'kitchen',
    'letter',
    'window',
    'river',
    'draft',
    'lantern',
    'orchard',
    'station',
    'notebook',
    'morning',
    'bridge',
    'recipe',
    'garden',
    'train',
    'quiet',
    'thunder',
    'ledger',
    'postcard',
    'shelf',
    'ferry',
    'clock',
    'market',
    'winter',
  ];
  final nodes = <AstralNodeInput>[];
  for (var i = 0; i < 1000; i++) {
    final text = [for (var j = 0; j < 30; j++) words[(i * 7 + j * 13 + i ~/ 3) % words.length]]
        .join(' ');
    nodes.add(
      AstralNodeInput(
        id: 'perf_$i',
        vector: Float32List.fromList(HashEmbedding.embed(text)),
        tags: [words[i % words.length]],
      ),
    );
  }
  final watch = Stopwatch()..start();
  final job = AstralLayout.start(AstralLayoutInput(nodes: nodes));
  var slices = 0;
  while (!job.run(const Duration(milliseconds: 4))) {
    slices++;
  }
  final result = job.result;
  stdout.writeln(
    'layout: ${watch.elapsedMilliseconds} ms, $slices slices, ${result.clusters.length} '
    'constellations, fallback=${result.fallback}, largest=${result.clusters.map((c) => c.count).reduce((a, b) => a > b ? a : b)}',
  );
}
