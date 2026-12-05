import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String kSiteUrl = 'https://scolarium-2as.onefd.edu.dz/';

void main() {
  runApp(const ScolariumApp());
}

class ScolariumApp extends StatelessWidget {
  const ScolariumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سكولاريوم',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1E5AA8),
        useMaterial3: true,
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const WebHome(),
    );
  }
}

class WebHome extends StatefulWidget {
  const WebHome({super.key});

  @override
  State<WebHome> createState() => _WebHomeState();
}

class _WebHomeState extends State<WebHome> {
  late final WebViewController _controller;
  double _progress = 0;
  bool _loading = true;
  bool _offline = false;
  bool _canGoBack = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p / 100);
          },
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _loading = true;
                _offline = false;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
            _updateBackState();
          },
          onUrlChange: (_) => _updateBackState(),
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) {
              if (mounted) {
                setState(() {
                  _loading = false;
                  _offline = true;
                });
              }
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(kSiteUrl));
  }

  Future<void> _updateBackState() async {
    final can = await _controller.canGoBack();
    if (mounted && can != _canGoBack) {
      setState(() => _canGoBack = can);
    }
  }

  void _retry() {
    setState(() {
      _offline = false;
      _loading = true;
      _progress = 0;
    });
    _controller.loadRequest(Uri.parse(kSiteUrl));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('سكولاريوم'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'تحديث',
              icon: const Icon(Icons.refresh),
              onPressed: _offline ? _retry : () => _controller.reload(),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_loading && !_offline)
              LinearProgressIndicator(
                value: _progress == 0 ? null : _progress,
                minHeight: 3,
              ),
            Expanded(
              child: _offline
                  ? _OfflineView(onRetry: _retry)
                  : WebViewWidget(controller: _controller),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineView extends StatelessWidget {
  final VoidCallback onRetry;
  const _OfflineView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 72,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'لا يوجد اتصال بالإنترنت أو تعذّر فتح الصفحة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
