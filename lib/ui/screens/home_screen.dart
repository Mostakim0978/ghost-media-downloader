import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/download_task.dart';
import '../../data/models/media_info.dart';
import '../../data/providers/media_provider.dart';
import '../../data/services/app_controller.dart';
import '../widgets/cyber_loader.dart';
import '../widgets/ghost_logo.dart';
import '../widgets/ghost_mascot.dart';
import '../widgets/glass_card.dart';
import '../widgets/media_preview_sheet.dart';
import '../widgets/neon_button.dart';
import 'media_player_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<String>? onOpenInBrowser;

  const HomeScreen({super.key, this.onOpenInBrowser});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _urlController = TextEditingController();
  CancelToken? _resolveCancelToken;
  bool _resolving = false;
  String? _errorMessage;
  MediaInfo? _lastResolved;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = GhostScope.of(context);
    final pending = app.consumePendingUrlForHome();
    if (pending != null && pending.isNotEmpty) {
      _urlController.text = pending;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _analyzeUrl();
      });
    }
  }

  @override
  void dispose() {
    _resolveCancelToken?.cancel();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (text.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Clipboard is empty.')),
          );
        }
        return;
      }
      final extracted = GhostFormatters.extractFirstUrl(text) ?? text;
      setState(() {
        _urlController.text = extracted;
        _errorMessage = null;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Clipboard access blocked. Paste directly into the field.'),
          ),
        );
      }
    }
  }

  Future<void> _analyzeUrl() async {
    final raw = _urlController.text.trim();
    if (raw.isEmpty) {
      setState(() => _errorMessage = 'Paste a video URL from a supported platform first.');
      return;
    }

    final app = GhostScope.of(context);
    _resolveCancelToken?.cancel();
    final token = CancelToken();
    _resolveCancelToken = token;

    setState(() {
      _resolving = true;
      _errorMessage = null;
    });

    try {
      final info = await app.provider.resolveMedia(raw, cancelToken: token);
      if (!mounted) return;
      setState(() {
        _resolving = false;
        _lastResolved = info;
      });
      await _showFormatPicker(info);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kind == ApiErrorKind.cancelled) {
        setState(() => _resolving = false);
        return;
      }
      setState(() {
        _resolving = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resolving = false;
        _errorMessage = 'Unexpected error: $e';
      });
    }
  }

  Future<void> _showFormatPicker(MediaInfo info) async {
    final app = GhostScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MediaPreviewSheet(
        media: info,
        onDownload: (selectedFormat) async {
          await app.downloads.enqueue(media: info, format: selectedFormat);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Download started: ${info.title}'),
                action: SnackBarAction(
                  label: 'View Queue',
                  textColor: GhostColors.neonCyan,
                  onPressed: () => app.setTab(1),
                ),
              ),
            );
          }
        },
      ),
    );
  }

  MascotMood _computeMood(AppController app) {
    if (_resolving) return MascotMood.analyzing;
    if (_errorMessage != null) return MascotMood.error;
    if (app.downloads.activeCount > 0) return MascotMood.downloading;
    if (_lastResolved != null) return MascotMood.ready;
    return MascotMood.idle;
  }

  String _mascotMessage(AppController app) {
    if (_resolving) return 'Extracting real streams from API...';
    if (_errorMessage != null) return 'Link failed — check URL or retry.';
    if (app.downloads.activeCount > 0) {
      return '${app.downloads.activeCount} active transfer${app.downloads.activeCount == 1 ? '' : 's'} running!';
    }
    if (_lastResolved != null) {
      return 'Found ${_lastResolved!.formats.length} stream${_lastResolved!.formats.length == 1 ? '' : 's'}!';
    }
    return 'Paste any supported link to begin.';
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;
    final detected = AppConstants.detectPlatform(_urlController.text);
    final recentDownloads = app.downloads.tasks.take(5).toList();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Bar
                Row(
                  children: [
                    if (width < 720)
                      const GhostLogo(iconSize: 36, fontSize: 19, showTagline: true)
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WELCOME BACK',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                              color: GhostColors.neonCyan.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'GHOST Command Deck',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    const Spacer(),
                    InkWell(
                      onTap: () => app.setTab(5),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: GhostColors.twilightSurface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: GhostColors.neonPurple.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: GhostColors.success,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              app.provider.providerName.contains('Proxy')
                                  ? 'API Proxy'
                                  : 'Direct API',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: GhostColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Hero Card: Anime Mascot + URL Input & Download Actions
                GlassCard(
                  highlightGlow: true,
                  padding: const EdgeInsets.all(18),
                  borderRadius: 22,
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _buildDownloaderInputSection(
                                context,
                                app,
                                detected,
                              ),
                            ),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 210,
                              child: GhostMascotWidget(
                                size: 122,
                                mood: _computeMood(app),
                                statusText: _mascotMessage(app),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Row(
                              children: [
                                GhostMascotWidget(
                                  size: 74,
                                  mood: _computeMood(app),
                                  compact: true,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'GHOST Media Extractor',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _mascotMessage(app),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: GhostColors.neonCyan,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildDownloaderInputSection(context, app, detected),
                          ],
                        ),
                ),
                const SizedBox(height: 18),

                // Download Statistics Row
                _buildStatsGrid(context, app, isWide),
                const SizedBox(height: 22),

                // Supported Platforms
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SUPPORTED PLATFORMS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: GhostColors.neonCyan,
                      ),
                    ),
                    Text(
                      'Tap to browse',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: GhostColors.textMuted.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppConstants.supportedPlatforms.map((platform) {
                    final isDetected = detected?.id == platform.id;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        widget.onOpenInBrowser?.call(platform.samplePortalUrl);
                        app.setTab(2);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 9),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: isDetected
                              ? platform.accentColor.withValues(alpha: 0.22)
                              : GhostColors.twilightSurface.withValues(alpha: 0.72),
                          border: Border.all(
                            color: isDetected
                                ? platform.accentColor
                                : platform.accentColor.withValues(alpha: 0.32),
                            width: isDetected ? 1.4 : 1,
                          ),
                          boxShadow: isDetected
                              ? GhostColors.neonGlow(
                                  color: platform.accentColor,
                                  blur: 14,
                                  opacity: 0.35,
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(platform.icon,
                                size: 17, color: platform.accentColor),
                            const SizedBox(width: 7),
                            Text(
                              platform.name,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: GhostColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Recent Downloads
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'RECENT DOWNLOADS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: GhostColors.neonCyan,
                      ),
                    ),
                    if (recentDownloads.isNotEmpty)
                      TextButton(
                        onPressed: () => app.setTab(1),
                        child: const Text(
                          'View All →',
                          style: TextStyle(
                            color: GhostColors.neonPurple,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recentDownloads.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: GhostColors.neonPurple.withValues(alpha: 0.14),
                          ),
                          child: const Icon(
                            Icons.cloud_download_outlined,
                            color: GhostColors.neonCyan,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'No downloads yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: GhostColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Paste a YouTube, TikTok, Instagram, Facebook, CapCut, or TeraBox link above to inspect real formats and download.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: GhostColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: recentDownloads
                        .map((t) => _buildRecentItem(context, app, t))
                        .toList(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDownloaderInputSection(
    BuildContext context,
    AppController app,
    SupportedPlatform? detected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _urlController,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          onChanged: (_) => setState(() {
            if (_errorMessage != null) _errorMessage = null;
          }),
          onSubmitted: (_) => _analyzeUrl(),
          style: const TextStyle(color: GhostColors.textPrimary, fontSize: 13.5),
          decoration: InputDecoration(
            hintText: 'Paste video URL (YouTube, TikTok, Instagram, FB, CapCut, TeraBox)',
            prefixIcon: Icon(
              detected?.icon ?? Icons.link_rounded,
              color: detected?.accentColor ?? GhostColors.neonCyan,
            ),
            suffixIcon: _urlController.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear',
                    onPressed: () {
                      _urlController.clear();
                      setState(() => _errorMessage = null);
                    },
                    icon: const Icon(Icons.close_rounded,
                        size: 18, color: GhostColors.textMuted),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            NeonButton(
              label: 'Paste',
              icon: Icons.content_paste_rounded,
              secondary: true,
              onPressed: _resolving ? null : _pasteFromClipboard,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _resolving
                  ? NeonButton(
                      label: 'Cancel',
                      icon: Icons.stop_rounded,
                      secondary: true,
                      accentColor: GhostColors.error,
                      onPressed: () {
                        _resolveCancelToken?.cancel();
                        setState(() => _resolving = false);
                      },
                    )
                  : NeonButton(
                      label: 'Analyze & Download',
                      icon: Icons.bolt_rounded,
                      onPressed: _analyzeUrl,
                    ),
            ),
          ],
        ),
        if (_resolving) ...[
          const SizedBox(height: 14),
          const Row(
            children: [
              CyberLoader(size: 26),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Contacting media API and inspecting available streams...',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: GhostColors.neonCyan,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GhostColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: GhostColors.error.withValues(alpha: 0.45)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: GhostColors.error, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: GhostColors.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatsGrid(BuildContext context, AppController app, bool isWide) {
    final items = [
      (
        label: 'Completed',
        value: '${app.downloads.totalDownloadsCompleted}',
        icon: Icons.check_circle_outline_rounded,
        color: GhostColors.success,
      ),
      (
        label: 'Active Queue',
        value: '${app.downloads.activeCount}',
        icon: Icons.bolt_rounded,
        color: GhostColors.neonCyan,
      ),
      (
        label: 'Data Saved',
        value: GhostFormatters.formatBytes(app.downloads.totalBytesDownloaded),
        icon: Icons.sd_storage_outlined,
        color: GhostColors.neonPurple,
      ),
      (
        label: 'Favorites',
        value: '${app.favorites.length}',
        icon: Icons.favorite_outline_rounded,
        color: GhostColors.cyberMagenta,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 4 : 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 84,
      ),
      itemBuilder: (context, i) {
        final s = items[i];
        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          borderRadius: 16,
          blurBackground: false,
          borderColor: s.color.withValues(alpha: 0.3),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: s.color.withValues(alpha: 0.16),
                ),
                child: Icon(s.icon, color: s.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: GhostColors.textPrimary,
                      ),
                    ),
                    Text(
                      s.label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: GhostColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecentItem(
    BuildContext context,
    AppController app,
    DownloadTask task,
  ) {
    final thumbUrl = app.provider.buildThumbnailUrl(task.thumbnailUrl);
    final statusColor = switch (task.status) {
      DownloadStatus.completed => GhostColors.success,
      DownloadStatus.downloading => GhostColors.neonCyan,
      DownloadStatus.queued => GhostColors.neonPurple,
      DownloadStatus.paused => GhostColors.warning,
      DownloadStatus.failed || DownloadStatus.cancelled => GhostColors.error,
    };

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      blurBackground: false,
      onTap: () => _openPlayer(context, app, task),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 64,
              height: 48,
              child: thumbUrl != null
                  ? Image.network(
                      thumbUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _miniThumb(task.isAudio),
                    )
                  : _miniThumb(task.isAudio),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: GhostColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                if (task.status == DownloadStatus.downloading)
                  NeonProgressBar(value: task.progress, height: 5)
                else
                  Text(
                    '${task.platform.toUpperCase()} • ${task.format.toUpperCase()} • '
                    '${task.downloadedBytes > 0 ? GhostFormatters.formatBytes(task.downloadedBytes) : task.status.name.toUpperCase()}',
                    style: TextStyle(fontSize: 11.5, color: statusColor),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Play',
            onPressed: () => _openPlayer(context, app, task),
            icon: const Icon(Icons.play_circle_fill_rounded,
                color: GhostColors.neonCyan, size: 28),
          ),
        ],
      ),
    );
  }

  void _openPlayer(BuildContext context, AppController app, DownloadTask task) {
    final streamUrl = app.provider.buildStreamUrl(
      task.mediaUrl,
      fileName: task.fileName,
      inline: true,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MediaPlayerScreen(
          title: task.title,
          platform: task.platform,
          format: task.format,
          quality: task.quality,
          isAudioOnly: task.isAudio,
          localFilePath: task.localFilePath,
          networkUrl: streamUrl,
          sourceUrl: task.sourceUrl,
          thumbnailUrl: app.provider.buildThumbnailUrl(task.thumbnailUrl),
          fileSizeBytes: task.totalBytes ?? task.downloadedBytes,
        ),
      ),
    );
  }

  Widget _miniThumb(bool isAudio) {
    return Container(
      decoration: const BoxDecoration(gradient: GhostColors.primaryGradient),
      child: Icon(
        isAudio ? Icons.music_note_rounded : Icons.movie_rounded,
        color: Colors.white,
        size: 22,
      ),
    );
  }
}
