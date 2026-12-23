import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../data/services/app_controller.dart';
import '../widgets/cyber_loader.dart';
import 'browser_pane.dart';

class BrowserScreen extends StatefulWidget {
  final String? externalInitialUrl;

  const BrowserScreen({super.key, this.externalInitialUrl});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final TextEditingController _addressCtrl =
      TextEditingController(text: 'https://www.youtube.com');
  BrowserPaneController? _paneController;
  String _currentUrl = 'https://www.youtube.com';
  bool _loading = false;
  bool _canBack = false;
  bool _canForward = false;

  @override
  void didUpdateWidget(covariant BrowserScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.externalInitialUrl != null &&
        widget.externalInitialUrl != oldWidget.externalInitialUrl) {
      _navigateTo(widget.externalInitialUrl!);
    }
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  void _navigateTo(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      if (trimmed.contains('.') && !trimmed.contains(' ')) {
        trimmed = 'https://$trimmed';
      } else {
        trimmed =
            'https://www.google.com/search?q=${Uri.encodeQueryComponent(trimmed)}';
      }
    }
    setState(() {
      _currentUrl = trimmed;
      _addressCtrl.text = trimmed;
    });
    _paneController?.loadUrl(trimmed);
  }

  Future<void> _copyCurrentUrl() async {
    await Clipboard.setData(ClipboardData(text: _currentUrl));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Page URL copied to clipboard.')),
      );
    }
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(_currentUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final isSupportedMedia = AppConstants.detectPlatform(_currentUrl) != null;

    return SafeArea(
      child: Column(
        children: [
          // Cyberpunk Browser Toolbar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            decoration: BoxDecoration(
              color: GhostColors.deepObsidian.withValues(alpha: 0.92),
              border: Border(
                bottom: BorderSide(
                  color: GhostColors.neonPurple.withValues(alpha: 0.28),
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: _canBack ? () => _paneController?.goBack() : null,
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: _canBack
                            ? GhostColors.textPrimary
                            : GhostColors.textMuted.withValues(alpha: 0.4),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Forward',
                      onPressed:
                          _canForward ? () => _paneController?.goForward() : null,
                      icon: Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: _canForward
                            ? GhostColors.textPrimary
                            : GhostColors.textMuted.withValues(alpha: 0.4),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: () => _paneController?.reload(),
                      icon: const Icon(Icons.refresh_rounded,
                          size: 20, color: GhostColors.neonCyan),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: TextField(
                          controller: _addressCtrl,
                          keyboardType: TextInputType.url,
                          textInputAction: TextInputAction.go,
                          onSubmitted: _navigateTo,
                          style: const TextStyle(
                              fontSize: 13, color: GhostColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Enter URL or search...',
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            prefixIcon: Icon(
                              _currentUrl.startsWith('https://')
                                  ? Icons.lock_outline_rounded
                                  : Icons.public_rounded,
                              size: 16,
                              color: _currentUrl.startsWith('https://')
                                  ? GhostColors.success
                                  : GhostColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy URL',
                      onPressed: _copyCurrentUrl,
                      icon: const Icon(Icons.copy_rounded,
                          size: 19, color: GhostColors.textSecondary),
                    ),
                    IconButton(
                      tooltip: 'Open External Browser',
                      onPressed: _openExternal,
                      icon: const Icon(Icons.open_in_new_rounded,
                          size: 19, color: GhostColors.neonPurple),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: AppConstants.supportedPlatforms.map((p) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                avatar: Icon(p.icon, size: 14, color: p.accentColor),
                                label: Text(p.name,
                                    style: const TextStyle(fontSize: 11.5)),
                                backgroundColor:
                                    GhostColors.twilightSurface.withValues(alpha: 0.8),
                                side: BorderSide(
                                    color: p.accentColor.withValues(alpha: 0.35)),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _navigateTo(p.samplePortalUrl),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: isSupportedMedia
                            ? GhostColors.neonCyan
                            : GhostColors.neonPurple,
                        foregroundColor: isSupportedMedia
                            ? GhostColors.voidBlack
                            : Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                      onPressed: () => app.sendUrlToDownloader(_currentUrl),
                      icon: const Icon(Icons.download_rounded, size: 16),
                      label: const Text('Extract'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_loading) const NeonProgressBar(value: null, height: 2.5),
          Expanded(
            child: buildPlatformBrowserPane(
              initialUrl: widget.externalInitialUrl ?? _currentUrl,
              onControllerReady: (ctrl) => _paneController = ctrl,
              onUrlChanged: (url) {
                if (mounted) {
                  setState(() {
                    _currentUrl = url;
                    _addressCtrl.text = url;
                  });
                }
              },
              onLoadingChanged: (busy) {
                if (mounted) setState(() => _loading = busy);
              },
              onNavStateChanged: (back, forward) {
                if (mounted) {
                  setState(() {
                    _canBack = back;
                    _canForward = forward;
                  });
                }
              },
              onOpenExternal: _openExternal,
              onSendToDownloader: (url) => app.sendUrlToDownloader(url),
            ),
          ),
        ],
      ),
    );
  }
}
