import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Opens the real web build in headless Chrome at the three reference sizes and saves
/// screenshots: the stream on first run (Guest Vault, "Today"), "All memories" with its
/// mist, and the lantern under a hovering pointer.
///
///     cd app
///     flutter build web --release --wasm
///     dart ../tool/perf/web_shots.dart build/web ../docs/evidence/phase1
///
/// Dependency free (dart:io and the Chrome DevTools protocol). The server binds to
/// 127.0.0.1 only.
Future<void> main(List<String> args) async {
  final dir = Directory(args.isNotEmpty ? args[0] : 'build/web');
  final out = Directory(args.length > 1 ? args[1] : 'shots')
    ..createSync(recursive: true);
  final chrome = _findChrome();
  if (chrome == null) {
    stderr.writeln('Chrome or Edge not found.');
    exitCode = 69;
    return;
  }

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    var path = request.uri.path == '/'
        ? '/index.html'
        : Uri.decodeComponent(request.uri.path);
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

  const debugPort = 9333;
  final profile = Directory.systemTemp.createTempSync('vesper_shots_profile_');
  final process = await Process.start(chrome, [
    '--headless=new',
    '--no-first-run',
    '--disable-extensions',
    '--user-data-dir=${profile.path}',
    '--remote-debugging-port=$debugPort',
    '--window-size=1500,1000',
    '--use-gl=angle',
    '--use-angle=swiftshader',
    '--enable-unsafe-swiftshader',
    '--hide-scrollbars',
    'http://127.0.0.1:${server.port}/',
  ]);
  unawaited(process.stderr.drain<void>());
  unawaited(process.stdout.drain<void>());

  try {
    final cdp = await _Cdp.connect(debugPort);
    await Future<void>.delayed(
      const Duration(seconds: 12),
    ); // boot, import the vault

    // Where to click the tabs and where to hover, per size, in dp.
    final plans = <_Plan>[
      _Plan(
        '390x844',
        390,
        844,
        today: const _P(78, 231),
        all: const _P(195, 231),
        hover: const _P(195, 430),
      ),
      _Plan(
        '1280x720',
        1280,
        720,
        today: const _P(295, 233),
        all: const _P(383, 233),
        hover: const _P(430, 420),
      ),
      _Plan(
        '1440x900',
        1440,
        900,
        today: const _P(309, 233),
        all: const _P(398, 233),
        hover: const _P(470, 520),
      ),
    ];
    for (final p in plans) {
      await cdp.send('Emulation.setDeviceMetricsOverride', {
        'width': p.width,
        'height': p.height,
        'deviceScaleFactor': 2,
        'mobile': false,
      });
      await Future<void>.delayed(const Duration(seconds: 3));

      // A fresh page per size, so every size starts on "Today" at the top.
      await cdp.send('Page.reload');
      await Future<void>.delayed(const Duration(seconds: 10));
      await cdp.move(const _P(2, 2));
      await cdp.shot('${out.path}/stream-today-${p.name}.png');

      await cdp.click(p.all);
      await cdp.move(const _P(2, 2));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await cdp.shot('${out.path}/stream-all-${p.name}.png');

      // Scroll to the three-week-old memories, where the mist starts to gather. The
      // wheel moves about 0.4 dp per unit, so these deltas are larger than the offset.
      await cdp.wheel(p.hover, 9500);
      await cdp.move(const _P(2, 2));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await cdp.shot('${out.path}/stream-mist-${p.name}.png');

      // Further down, the six-month-old ones, and the lantern clearing the mist under
      // the pointer.
      await cdp.wheel(p.hover, 7000);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      await cdp.move(const _P(2, 2));
      await cdp.move(p.hover);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      await cdp.shot('${out.path}/stream-lantern-${p.name}.png');
      await cdp.move(const _P(2, 2));
      stdout.writeln('captured ${p.name}');
    }
    await cdp.close();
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
      // Chrome may still hold a file; the OS cleans the temp folder later.
    }
  }
}

class _P {
  const _P(this.x, this.y);

  final double x;
  final double y;
}

class _Plan {
  _Plan(
    this.name,
    this.width,
    this.height, {
    required this.today,
    required this.all,
    required this.hover,
  });

  final String name;
  final int width;
  final int height;
  final _P today;
  final _P all;
  final _P hover;
}

/// The little bit of the Chrome DevTools protocol this needs.
class _Cdp {
  _Cdp._(this._socket) {
    _socket.listen((message) {
      final json = jsonDecode(message as String) as Map<String, dynamic>;
      final id = json['id'];
      if (id is int) _pending.remove(id)?.complete(json);
    });
  }

  final WebSocket _socket;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};
  int _next = 1;

  static Future<_Cdp> connect(int port) async {
    for (var i = 0; i < 60; i++) {
      try {
        final client = HttpClient();
        final request = await client.getUrl(
          Uri.parse('http://127.0.0.1:$port/json'),
        );
        final body = await (await request.close())
            .transform(utf8.decoder)
            .join();
        client.close();
        final pages = (jsonDecode(body) as List).cast<Map<String, dynamic>>();
        final page = pages.firstWhere((t) => t['type'] == 'page');
        return _Cdp._(
          await WebSocket.connect(page['webSocketDebuggerUrl'] as String),
        );
      } on Object {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    throw StateError('Chrome DevTools did not come up on port $port');
  }

  Future<Map<String, dynamic>> send(
    String method, [
    Map<String, Object?> params = const {},
  ]) {
    final id = _next++;
    final done = Completer<Map<String, dynamic>>();
    _pending[id] = done;
    _socket.add(jsonEncode({'id': id, 'method': method, 'params': params}));
    return done.future.timeout(const Duration(seconds: 30));
  }

  Future<void> shot(String path) async {
    final result = await send('Page.captureScreenshot', {'format': 'png'});
    final data = (result['result'] as Map<String, dynamic>)['data'] as String;
    File(path).writeAsBytesSync(base64Decode(data));
  }

  Future<void> move(_P p) => send('Input.dispatchMouseEvent', {
    'type': 'mouseMoved',
    'x': p.x,
    'y': p.y,
  });

  Future<void> click(_P p) async {
    await move(p);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    for (final type in ['mousePressed', 'mouseReleased']) {
      await send('Input.dispatchMouseEvent', {
        'type': type,
        'x': p.x,
        'y': p.y,
        'button': 'left',
        'clickCount': 1,
      });
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
  }

  Future<void> wheel(_P p, double deltaY) => send('Input.dispatchMouseEvent', {
    'type': 'mouseWheel',
    'x': p.x,
    'y': p.y,
    'deltaX': 0,
    'deltaY': deltaY,
  });

  Future<void> close() => _socket.close();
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
    _ => ContentType.binary,
  };
}
