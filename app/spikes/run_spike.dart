// Serves build/spike on 127.0.0.1 and opens it in headless Chrome, Edge and Firefox,
// once without and once with cross-origin isolation headers (COOP/COEP), collecting
// the result each page reports to /report. Windows paths; spike-only tooling.
//
//   dart spikes/run_spike.dart
import 'dart:async';
import 'dart:io';

const _port = 8765;
const _mime = {
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript',
  'mjs': 'text/javascript',
  'wasm': 'application/wasm',
  'json': 'application/json',
  'png': 'image/png',
  'otf': 'font/otf',
  'ttf': 'font/ttf',
  'frag': 'application/octet-stream',
  'bin': 'application/octet-stream',
};

final _browsers = <String, List<String> Function(String url, String profile)>{
  r'C:\Program Files\Google\Chrome\Application\chrome.exe': (url, profile) => [
    '--headless=new', '--disable-gpu', '--no-first-run', '--user-data-dir=$profile', url, //
  ],
  r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe': (url, profile) => [
    '--headless=new', '--disable-gpu', '--no-first-run', '--user-data-dir=$profile', url, //
  ],
  r'C:\Program Files\Mozilla Firefox\firefox.exe': (url, profile) => [
    '-headless', '-no-remote', '-profile', profile, url, //
  ],
};

Future<void> main() async {
  final root = Directory('build/spike');
  if (!root.existsSync()) {
    stderr.writeln(
      'Build first: flutter build web --wasm -t spikes/fts5_spike.dart -o build/spike',
    );
    exit(1);
  }
  var isolated = false;
  Completer<String>? pending;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
  server.listen((req) async {
    if (req.uri.path == '/report') {
      final r = req.uri.queryParameters['r'] ?? '';
      if (pending != null && !pending.isCompleted) pending.complete(r);
      req.response.statusCode = 204;
      await req.response.close();
      return;
    }
    final path = req.uri.path == '/' ? '/index.html' : req.uri.path;
    final file = File('${root.path}${Uri.decodeComponent(path)}');
    if (!file.existsSync()) {
      req.response.statusCode = 404;
      await req.response.close();
      return;
    }
    final ext = path.split('.').last;
    req.response.headers.set('content-type', _mime[ext] ?? 'application/octet-stream');
    req.response.headers.set('cache-control', 'no-store');
    if (isolated) {
      req.response.headers.set('cross-origin-opener-policy', 'same-origin');
      req.response.headers.set('cross-origin-embedder-policy', 'require-corp');
    }
    await req.response.addStream(file.openRead());
    await req.response.close();
  });

  final results = <String>[];
  for (final iso in [false, true]) {
    isolated = iso;
    for (final entry in _browsers.entries) {
      final exe = entry.key;
      final name = exe.split(r'\').last;
      if (!File(exe).existsSync()) {
        results.add('$name isolated=$iso: NOT INSTALLED');
        continue;
      }
      final profile = Directory('build/spike-profiles/$name-$iso')..createSync(recursive: true);
      pending = Completer<String>();
      final proc = await Process.start(
        exe,
        entry.value('http://127.0.0.1:$_port/', profile.absolute.path),
      );
      unawaited(proc.stdout.drain<void>());
      unawaited(proc.stderr.drain<void>());
      final r = await pending.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () => 'TIMEOUT (no report in 60 s)',
      );
      proc.kill();
      await Process.run('taskkill', ['/F', '/T', '/PID', '${proc.pid}']);
      results.add('$name isolated=$iso: $r');
      stdout.writeln(results.last);
    }
  }
  await server.close(force: true);
  stdout.writeln('\n=== FTS5 spike summary ===\n${results.join('\n')}');
}
