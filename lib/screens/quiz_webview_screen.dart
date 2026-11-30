import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';

/// Quiz Maker quiz — opens in a WebView.
///
/// The quiz is a website web quiz (built from a shortcode), so it is
/// not rebuilt natively — the full quiz loads from the website, and
/// the result is shown there too.
///
/// NOTE: Ads are never shown here — quiz buttons always stay clear.
class QuizWebViewScreen extends StatefulWidget {
  final String url;
  final String title;

  const QuizWebViewScreen({
    super.key,
    required this.url,
    required this.title,
  });

  @override
  State<QuizWebViewScreen> createState() => _QuizWebViewScreenState();
}

class _QuizWebViewScreenState extends State<QuizWebViewScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            if (mounted) setState(() => _loadFailed = false);
          },
          onWebResourceError: (_) {
            if (mounted) setState(() => _loadFailed = true);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  void _reload() {
    setState(() {
      _loadFailed = false;
      _progress = 0;
    });
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    final loading = !_loadFailed && _progress < 100;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 17),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: _reload,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: _progress < 100
              ? LinearProgressIndicator(
                  value: _progress / 100,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Colors.white,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
      body: _loadFailed
          ? AppEmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Quiz could not load',
              subtitle:
                  'The quiz could not load. Please check your internet and try again.',
              action: ElevatedButton.icon(
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            )
          : Stack(
              children: [
                WebViewWidget(controller: _controller),
                // Loading overlay: a proper indicator with progress
                // instead of a blank white page while the quiz loads.
                if (loading)
                  Container(
                    color: AppColors.background,
                    child: AppLoadingState(
                      message: _progress > 0
                          ? 'Loading quiz… $_progress%'
                          : 'Loading quiz…',
                    ),
                  ),
              ],
            ),
    );
  }
}
