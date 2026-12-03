<<<<<<< HEAD
import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
=======
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/avatar_wardrobe/avatar_wardrobe_screen.dart';
import 'presentation/screens/battle_arena/battle_arena_screen.dart';
import 'presentation/screens/boot/boot_screen.dart';
import 'presentation/screens/home_player/home_player_screen.dart';
import 'presentation/screens/results/results_screen.dart';

final _router = GoRouter(
  initialLocation: '/boot',
  routes: [
    GoRoute(path: '/boot', builder: (context, state) => const BootScreen()),
    GoRoute(path: '/', builder: (context, state) => const HomePlayerScreen()),
    GoRoute(
      path: '/wardrobe',
      builder: (context, state) => const AvatarWardrobeScreen(),
    ),
    GoRoute(
      path: '/arena',
      builder: (context, state) => const BattleArenaScreen(),
    ),
    GoRoute(
      path: '/results',
      builder: (context, state) => const ResultsScreen(),
    ),
  ],
);
>>>>>>> ac9605bb2c296b2694ea0e98e5c569b7d0b2611f

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
<<<<<<< HEAD
  runApp(const BeatRoyaleMobileApp());
}

class BeatRoyaleMobileApp extends StatelessWidget {
  const BeatRoyaleMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Beat Royale',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xff090b13),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff00f5d4),
          brightness: Brightness.dark,
        ),
      ),
      home: const BeatRoyaleWebView(),
    );
  }
}

class BeatRoyaleWebView extends StatefulWidget {
  const BeatRoyaleWebView({super.key});

  @override
  State<BeatRoyaleWebView> createState() => _BeatRoyaleWebViewState();
}

class _BeatRoyaleWebViewState extends State<BeatRoyaleWebView> {
  late final WebViewController _controller;
  HttpServer? _assetServer;
  String? _loadError;
  bool _pageLoaded = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    _initializeWebView();
  }

  Future<void> _initializeWebView() async {
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setBackgroundColor(const Color(0xff090b13));
      await _controller.setOnConsoleMessage(
        (message) => debugPrint('Beat Royale WebView: ${message.message}'),
      );
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _pageLoaded = true);
          },
          onWebResourceError: (error) {
            debugPrint(
              'Beat Royale WebView resource error: '
              '${error.url} (${error.errorCode}): ${error.description}',
            );
            if (mounted && (error.isForMainFrame ?? false)) {
              setState(() => _loadError = error.description);
            }
          },
        ),
      );
      await _startAssetServer();
      await _controller.loadRequest(
        Uri.parse('http://localhost:${_assetServer!.port}/index.html'),
      );
    } catch (error) {
      if (mounted) setState(() => _loadError = error.toString());
    }
  }

  Future<void> _startAssetServer() async {
    if (_assetServer != null) return;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _assetServer = server;
    server.listen((request) => unawaited(_serveAsset(request)));
  }

  Future<void> _serveAsset(HttpRequest request) async {
    final response = request.response;
    if (request.method != 'GET' && request.method != 'HEAD') {
      response.statusCode = HttpStatus.methodNotAllowed;
      await response.close();
      return;
    }

    final path = request.uri.path;
    final relativePath = path == '/' ? 'index.html' : path.substring(1);
    if (relativePath == 'favicon.ico') {
      response.statusCode = HttpStatus.noContent;
      await response.close();
      return;
    }
    if (relativePath.contains('..')) {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return;
    }

    try {
      final asset = await rootBundle.load('assets/web/$relativePath');
      final bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );
      response.statusCode = HttpStatus.ok;
      response.headers.contentType = _contentTypeFor(relativePath);
      response.headers.contentLength = bytes.length;
      if (request.method != 'HEAD') response.add(bytes);
    } on FlutterError catch (error) {
      debugPrint('Beat Royale asset missing: $relativePath ($error)');
      response.statusCode = HttpStatus.notFound;
      response.headers.contentType = ContentType.text;
      response.write('Asset not found');
    }
    await response.close();
  }

  ContentType _contentTypeFor(String path) {
    switch (path.split('.').last.toLowerCase()) {
      case 'html':
        return ContentType.html;
      case 'js':
        return ContentType('text', 'javascript', charset: 'utf-8');
      case 'jpg':
      case 'jpeg':
        return ContentType('image', 'jpeg');
      case 'png':
        return ContentType('image', 'png');
      case 'mp3':
        return ContentType('audio', 'mpeg');
      case 'glb':
        return ContentType('model', 'gltf-binary');
      default:
        return ContentType.binary;
    }
  }

  Future<void> _retry() async {
    setState(() {
      _loadError = null;
      _pageLoaded = false;
    });
    await _initializeWebView();
  }

  @override
  void dispose() {
    final server = _assetServer;
    if (server != null) unawaited(server.close(force: true));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          WebViewWidget(controller: _controller),
          if (!_pageLoaded && _loadError == null)
            const ColoredBox(
              color: Color(0xff090b13),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xff00f5d4)),
                    SizedBox(height: 14),
                    Text(
                      'CARGANDO BEAT ROYALE',
                      style: TextStyle(
                        color: Color(0xffd9e3ed),
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_loadError case final error?)
            ColoredBox(
              color: const Color(0xff090b13),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xffffbd55),
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'NO SE PUDO ABRIR EL JUEGO',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xffaeb9ca)),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _retry,
                        child: const Text('REINTENTAR'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
=======
  runApp(const ProviderScope(child: BeatRoyaleApp()));
}

class BeatRoyaleApp extends StatelessWidget {
  const BeatRoyaleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Beat Fire Royale',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: _router,
>>>>>>> ac9605bb2c296b2694ea0e98e5c569b7d0b2611f
    );
  }
}
