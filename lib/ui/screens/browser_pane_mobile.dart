import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'browser_pane.dart';

class _MobileBrowserPane extends StatefulWidget {
  final String initialUrl;
  final ValueChanged<BrowserPaneController> onControllerReady;
  final ValueChanged<String> onUrlChanged;
  final ValueChanged<bool> onLoadingChanged;
  final void Function(bool canBack, bool canForward) onNavStateChanged;

  const _MobileBrowserPane({
    required this.initialUrl,
    required this.onControllerReady,
    required this.onUrlChanged,
    required this.onLoadingChanged,
    required this.onNavStateChanged,
  });

  @override
  State<_MobileBrowserPane> createState() => _MobileBrowserPaneState();
}

class _MobileBrowserPaneState extends State<_MobileBrowserPane>
    implements BrowserPaneController {
  late final WebViewController _webViewController;

  @override
  void initState() {
    super.initState();
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF06040D))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            widget.onLoadingChanged(true);
            widget.onUrlChanged(url);
            _syncNavButtons();
          },
          onPageFinished: (url) {
            widget.onLoadingChanged(false);
            widget.onUrlChanged(url);
            _syncNavButtons();
          },
          onUrlChange: (change) {
            if (change.url != null) {
              widget.onUrlChanged(change.url!);
            }
            _syncNavButtons();
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.initialUrl));

    widget.onControllerReady(this);
  }

  Future<void> _syncNavButtons() async {
    final back = await _webViewController.canGoBack();
    final forward = await _webViewController.canGoForward();
    widget.onNavStateChanged(back, forward);
  }

  @override
  Future<void> loadUrl(String url) async {
    await _webViewController.loadRequest(Uri.parse(url));
  }

  @override
  Future<void> goBack() async {
    if (await _webViewController.canGoBack()) {
      await _webViewController.goBack();
      await _syncNavButtons();
    }
  }

  @override
  Future<void> goForward() async {
    if (await _webViewController.canGoForward()) {
      await _webViewController.goForward();
      await _syncNavButtons();
    }
  }

  @override
  Future<void> reload() async {
    await _webViewController.reload();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _webViewController);
  }
}

Widget buildBrowserPane({
  required String initialUrl,
  required ValueChanged<BrowserPaneController> onControllerReady,
  required ValueChanged<String> onUrlChanged,
  required ValueChanged<bool> onLoadingChanged,
  required void Function(bool canBack, bool canForward) onNavStateChanged,
  required VoidCallback onOpenExternal,
  required ValueChanged<String> onSendToDownloader,
}) {
  return _MobileBrowserPane(
    initialUrl: initialUrl,
    onControllerReady: onControllerReady,
    onUrlChanged: onUrlChanged,
    onLoadingChanged: onLoadingChanged,
    onNavStateChanged: onNavStateChanged,
  );
}
