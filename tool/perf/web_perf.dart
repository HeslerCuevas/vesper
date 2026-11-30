import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Runs the 200-card scroll benchmark (spec 01 task 8.6) in headless Chrome against a
/// build made with `--dart-define=VESPER_PERF=true`, and prints the engine's frame
/// timings.
///
///     cd app
///     flutter build web --release --wasm --dart-define=VESPER_PERF=true
///     dart ../tool/perf/web_perf.dart build/web 1280x720
///
/// Dependency free. The server binds to 127.0.0.1 only. Headless Chrome rasterizes with
/// SwiftShader (software), so the numbers are a floor: a real GPU is faster.
Future<void> main(List<String> args) async {
  final dir = Directory(args.isNotEmpty ? args[0] : 'build/web');
  final size = args.length > 1 ? args[1] : '1280x720';
  final chrome = _findChrome();
  if (chrome == null) {
    stderr.writeln('Chrome or Edge not found.');
    exitCode = 69;
    return;
  }
  if (!File('${dir.path}/index.html').existsSync()) {
    stderr.writeln('No build in ${dir.path}. Run flutter build web first.');
    exitCode = 66;
    return;
  }

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    var path = request.uri.path == '/' ? '/index.html' : request.uri.path;
    path = Uri.decodeComponent(path);
    final file = File('${dir.path}$path');
    if (path.contains('..') || !file.existsSync()) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    request.response.headers.contentType = _contentType(path);
    await request.response.addStream(file.openRead());
    await request.response.close();
  });
  final url = 'http://127.0.0.1:${server.port}/';

  final profile = Directory.systemTemp.createTempSync('vesper_perf_profile_');
  final process = await Process.start(chrome, [
    '--headless=new',
    '--no-first-run',
    '--disable-extensions',
    '--user-data-dir=${profile.path}',
    '--window-size=${size.replaceAll('x', ',')}',
    '--force-device-scale-factor=1',
    '--use-gl=angle',
    '--use-angle=swiftshader',
    '--enable-unsafe-swiftshader',
    '--disable-background-timer-throttling',
    '--disable-renderer-backgrounding',
    '--disable-backgrounding-occluded-windows',
    '--enable-logging=stderr',
    '--v=0',
    url,
  ]);

  final result = Completer<String>();
  void scan(Stream<List<int>> stream) => stream
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) {
        final step = line.indexOf('VESPER_PERF_STEP');
        if (step >= 0) stdout.writeln(line.substring(step));
        final i = line.indexOf('VESPER_PERF_RESULT');
        if (i >= 0 && !result.isCompleted) {
          var json = line.substring(i + 'VESPER_PERF_RESULT'.length).trim();
          final end = json.lastIndexOf('}');
          if (end >= 0) json = json.substring(0, end + 1);
          result.complete(json);
        }
      });
  scan(process.stderr);
  scan(process.stdout);

  try {
    final json = await result.future.timeout(const Duration(seconds: 420));
    final data =
        jsonDecode(json.replaceAll(r'\"', '"')) as Map<String, dynamic>;
    stdout.writeln('size: $size');
    stdout.writeln(const JsonEncoder.withIndent('  ').convert(data));
  } on TimeoutException {
    stderr.writeln(
      'No VESPER_PERF_RESULT within 420 s. Was the build made with VESPER_PERF=true?',
    );
    exitCode = 70;
  } finally {
    if (Platform.isWindows) {
      await Process.run('taskkill', ['/PID', '${process.pid}', '/T', '/F']);
    } else {
      process.kill();
    }
    await server.close(force: true);
    await Future<void>.delayed(const Duration(seconds: 1));
    try {
      profile.deleteSync(recursive: true);
    } on FileSystemException {
      // Chrome may still hold a file; the OS temp folder is cleaned up later.
    }
  }
}

String? _findChrome() {
  const candidates = [
    r'C:\Program Files\Google\Chrome\Application\chrome.exe',
    r'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
    r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
    '/usr/bin/google-chrome',
    '/usr/bin/chromium',
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  ];
  for (final c in candidates) {
    if (File(c).existsSync()) return c;
  }
  return null;
}

ContentType _contentType(String path) {
  final ext = path.split('.').last.toLowerCase();
  return switch (ext) {
    'html' => ContentType.html,
    'js' || 'mjs' => ContentType('text', 'javascript', charset: 'utf-8'),
    'wasm' => ContentType('application', 'wasm'),
    'json' => ContentType.json,
    'png' => ContentType('image', 'png'),
    'css' => ContentType('text', 'css'),
    'ttf' => ContentType('font', 'ttf'),
    'otf' => ContentType('font', 'otf'),
    'frag' => ContentType.binary,
    _ => ContentType.binary,
  };
}
