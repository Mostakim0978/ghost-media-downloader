import 'package:material_ui/material_ui.dart';

import 'browser_pane_mobile.dart'
    if (dart.library.js_interop) 'browser_pane_web.dart' as impl;

abstract class BrowserPaneController {
  Future<void> loadUrl(String url);
  Future<void> goBack();
  Future<void> goForward();
  Future<void> reload();
}

Widget buildPlatformBrowserPane({
  required String initialUrl,
  required ValueChanged<BrowserPaneController> onControllerReady,
  required ValueChanged<String> onUrlChanged,
  required ValueChanged<bool> onLoadingChanged,
  required void Function(bool canBack, bool canForward) onNavStateChanged,
  required VoidCallback onOpenExternal,
  required ValueChanged<String> onSendToDownloader,
}) =>
    impl.buildBrowserPane(
      initialUrl: initialUrl,
      onControllerReady: onControllerReady,
      onUrlChanged: onUrlChanged,
      onLoadingChanged: onLoadingChanged,
      onNavStateChanged: onNavStateChanged,
      onOpenExternal: onOpenExternal,
      onSendToDownloader: onSendToDownloader,
    );
