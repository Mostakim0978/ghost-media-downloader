import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/services/app_controller.dart';
import '../widgets/cyber_loader.dart';
import '../widgets/glass_card.dart';
import 'video_controller_factory.dart';

class MediaPlayerScreen extends StatefulWidget {
  final String title;
  final String platform;
  final String format;
  final String quality;
  final bool isAudioOnly;
  final String? localFilePath;
  final String? networkUrl;
  final String? sourceUrl;
  final String? thumbnailUrl;
  final int? fileSizeBytes;

  const MediaPlayerScreen({
    super.key,
    required this.title,
    required this.platform,
    required this.format,
    required this.quality,
    this.isAudioOnly = false,
    this.localFilePath,
    this.networkUrl,
    this.sourceUrl,
    this.thumbnailUrl,
    this.fileSizeBytes,
  });

  @override
  State<MediaPlayerScreen> createState() => _MediaPlayerScreenState();
}

class _MediaPlayerScreenState extends State<MediaPlayerScreen> {
  VideoPlayerController? _controller;
  CancelToken? _bufferCancelToken;
  String? _tempPreviewFilePath;

  bool _initializing = true;
  String _loadingStatus = 'Connecting to media stream...';
  double? _bufferProgress;
  String? _error;
  bool _showControls = true;
  bool _fullscreen = false;
  double _volume = 1.0;
  double _speed = 1.0;
  Timer? _hideTimer;

  static const List<double> _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
  static const Map<String, String> _streamHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    'Accept': '*/*',
  };

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _disposeCurrentController() async {
    final old = _controller;
    _controller = null;
    if (old != null) {
      await old.dispose();
    }
  }

  Future<void> _initPlayer() async {
    _bufferCancelToken?.cancel();
    await _disposeCurrentController();

    if (!mounted) return;
    setState(() {
      _initializing = true;
      _loadingStatus = 'Connecting to media stream...';
      _bufferProgress = null;
      _error = null;
    });

    // 1. Prefer existing local downloaded file on Android/iOS
    if (!kIsWeb &&
        widget.localFilePath != null &&
        widget.localFilePath!.isNotEmpty) {
      final localCtrl = createLocalVideoController(widget.localFilePath!);
      if (localCtrl != null) {
        final ok = await _attachAndStart(localCtrl);
        if (ok) return;
      }
    }

    final netUrl = widget.networkUrl?.trim();
    if (netUrl == null || netUrl.isEmpty) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = 'No playable media file or stream URL is available.';
        });
      }
      return;
    }

    // 2. Try direct ExoPlayer / AVPlayer / HTML5 network stream with browser headers
    try {
      final directCtrl = VideoPlayerController.networkUrl(
        Uri.parse(netUrl),
        httpHeaders: _streamHeaders,
        formatHint: VideoFormat.other,
      );
      final ok = await _attachAndStart(
        directCtrl,
        timeout: const Duration(seconds: 12),
      );
      if (ok) return;
    } catch (_) {
      // Fall through to local preview cache buffering on mobile
    }

    // 3. Mobile smart fallback: buffer chunked / Range-less proxy stream to temp file
    if (!kIsWeb) {
      final token = CancelToken();
      _bufferCancelToken = token;
      if (mounted) {
        setState(() {
          _loadingStatus = 'Buffering preview for smooth playback...';
          _bufferProgress = null;
        });
      }

      try {
        final cachedPath = await bufferPreviewToTempFile(
          url: netUrl,
          extension: widget.format,
          cancelToken: token,
          onProgress: (received, total) {
            if (!mounted) return;
            setState(() {
              _loadingStatus = total != null && total > 0
                  ? 'Buffering preview... ${GhostFormatters.formatBytes(received)} / ${GhostFormatters.formatBytes(total)}'
                  : 'Buffering preview... ${GhostFormatters.formatBytes(received)}';
              _bufferProgress = (total != null && total > 0)
                  ? (received / total).clamp(0.0, 1.0)
                  : null;
            });
          },
        );

        if (!mounted || token.isCancelled) return;
        if (cachedPath != null) {
          _tempPreviewFilePath = cachedPath;
          final fileCtrl = createLocalVideoController(cachedPath);
          if (fileCtrl != null) {
            final ok = await _attachAndStart(fileCtrl);
            if (ok) return;
          }
        }
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel) return;
        if (mounted) {
          setState(() {
            _initializing = false;
            _error =
                'Could not load media stream. The link may have expired — try re-extracting the URL.\n(${e.message ?? e.type.name})';
          });
        }
        return;
      } catch (e) {
        if (mounted) {
          setState(() {
            _initializing = false;
            _error = e.toString().replaceFirst('Exception: ', '');
          });
        }
        return;
      }
    }

    if (mounted) {
      setState(() {
        _initializing = false;
        _error =
            'Preview playback could not start. The stream link may have expired or the upstream host returned an unsupported format.';
      });
    }
  }

  Future<bool> _attachAndStart(
    VideoPlayerController ctrl, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      await ctrl.initialize().timeout(timeout);
      if (!mounted) {
        await ctrl.dispose();
        return false;
      }
      if (ctrl.value.hasError) {
        await ctrl.dispose();
        return false;
      }
      await ctrl.setVolume(_volume);
      await ctrl.setPlaybackSpeed(_speed);
      await ctrl.play();

      _controller = ctrl;
      setState(() => _initializing = false);
      _scheduleHideControls();
      return true;
    } catch (_) {
      try {
        await ctrl.dispose();
      } catch (_) {}
      return false;
    }
  }

  void _scheduleHideControls() {
    _hideTimer?.cancel();
    if (!widget.isAudioOnly) {
      _hideTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && (_controller?.value.isPlaying ?? false)) {
          setState(() => _showControls = false);
        }
      });
    }
  }

  Future<void> _togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
      setState(() => _showControls = true);
    } else {
      await ctrl.play();
      _scheduleHideControls();
    }
  }

  Future<void> _seekBy(Duration delta) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final dur = ctrl.value.duration;
    var target = ctrl.value.position + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (dur > Duration.zero && target > dur) target = dur;
    await ctrl.seekTo(target);
    _scheduleHideControls();
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _fullscreen = !_fullscreen);
    if (!kIsWeb) {
      if (_fullscreen) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      } else {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      }
    }
  }

  Future<void> _setSpeed(double speed) async {
    setState(() => _speed = speed);
    await _controller?.setPlaybackSpeed(speed);
  }

  Future<void> _setVolume(double vol) async {
    setState(() => _volume = vol);
    await _controller?.setVolume(vol);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _bufferCancelToken?.cancel();
    if (_fullscreen && !kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    _controller?.dispose();
    unawaited(deleteTempPreviewFile(_tempPreviewFilePath));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final ctrl = _controller;
    final initialized = ctrl != null && ctrl.value.isInitialized;

    // Static obsidian background keeps GPU/CPU cool during hardware video decoding.
    return Scaffold(
      backgroundColor: GhostColors.voidBlack,
      body: SafeArea(
        top: !_fullscreen,
        bottom: !_fullscreen,
        child: Column(
          children: [
            if (!_fullscreen) _buildTopBar(context, app),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _showControls = !_showControls);
                  if (_showControls) _scheduleHideControls();
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_initializing)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CyberLoader(size: 52, label: _loadingStatus),
                            if (_bufferProgress != null) ...[
                              const SizedBox(height: 16),
                              SizedBox(
                                width: 220,
                                child: NeonProgressBar(value: _bufferProgress),
                              ),
                            ],
                          ],
                        ),
                      )
                    else if (_error != null)
                      _buildErrorState()
                    else if (initialized)
                      ValueListenableBuilder<VideoPlayerValue>(
                        valueListenable: ctrl,
                        builder: (context, value, _) {
                          if (value.hasError) {
                            return _buildErrorState(
                              overrideMessage: value.errorDescription,
                            );
                          }
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              if (widget.isAudioOnly)
                                _buildAudioVisualizer(value.isPlaying)
                              else
                                Center(
                                  child: AspectRatio(
                                    aspectRatio: value.aspectRatio > 0
                                        ? value.aspectRatio
                                        : 16 / 9,
                                    child: VideoPlayer(ctrl),
                                  ),
                                ),
                              if (_showControls)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.black.withValues(alpha: 0.65),
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: 0.85),
                                        ],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        if (_fullscreen)
                                          _buildTopBar(context, app)
                                        else
                                          const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            _transportButton(
                                              Icons.replay_10_rounded,
                                              () => _seekBy(
                                                  const Duration(seconds: -10)),
                                            ),
                                            const SizedBox(width: 22),
                                            InkWell(
                                              onTap: _togglePlayPause,
                                              borderRadius:
                                                  BorderRadius.circular(40),
                                              child: Container(
                                                width: 66,
                                                height: 66,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  gradient:
                                                      GhostColors.primaryGradient,
                                                  boxShadow: GhostColors.neonGlow(
                                                    color: GhostColors.neonCyan,
                                                    blur: 18,
                                                  ),
                                                ),
                                                child: Icon(
                                                  value.isPlaying
                                                      ? Icons.pause_rounded
                                                      : Icons.play_arrow_rounded,
                                                  color: Colors.white,
                                                  size: 36,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 22),
                                            _transportButton(
                                              Icons.forward_10_rounded,
                                              () => _seekBy(
                                                  const Duration(seconds: 10)),
                                            ),
                                          ],
                                        ),
                                        _buildBottomControls(
                                          value.duration,
                                          value.position,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, AppController app) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon:
                const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: GhostColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${widget.platform.toUpperCase()} • ${widget.quality} • ${widget.format.toUpperCase()}',
                  style: const TextStyle(
                    color: GhostColors.neonCyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Media Info',
            onPressed: () => _showInfoSheet(context),
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: () => app.saver.shareMedia(
              title: widget.title,
              localFilePath: widget.localFilePath ?? _tempPreviewFilePath,
              sourceUrl: widget.sourceUrl,
            ),
            icon: const Icon(Icons.share_rounded, color: GhostColors.neonCyan),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(Duration duration, Duration position) {
    final maxMs =
        duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
    final curMs = position.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: GhostColors.neonCyan,
              inactiveTrackColor: GhostColors.neonPurple.withValues(alpha: 0.25),
              thumbColor: Colors.white,
              overlayColor: GhostColors.neonCyan.withValues(alpha: 0.25),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              min: 0,
              max: maxMs,
              value: curMs,
              onChanged: (v) {
                _controller?.seekTo(Duration(milliseconds: v.round()));
              },
            ),
          ),
          Row(
            children: [
              Text(
                '${GhostFormatters.formatDuration(position)} / ${GhostFormatters.formatDuration(duration)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: _volume > 0 ? 'Mute' : 'Unmute',
                onPressed: () => _setVolume(_volume > 0 ? 0.0 : 1.0),
                icon: Icon(
                  _volume == 0
                      ? Icons.volume_off_rounded
                      : (_volume < 0.5
                          ? Icons.volume_down_rounded
                          : Icons.volume_up_rounded),
                  color: Colors.white,
                  size: 20,
                ),
              ),
              SizedBox(
                width: 78,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: GhostColors.neonPurple,
                    inactiveTrackColor: Colors.white24,
                    thumbColor: GhostColors.neonCyan,
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                  ),
                  child: Slider(
                    min: 0,
                    max: 1,
                    value: _volume,
                    onChanged: _setVolume,
                  ),
                ),
              ),
              PopupMenuButton<double>(
                tooltip: 'Playback Speed',
                color: GhostColors.elevatedCard,
                onSelected: _setSpeed,
                itemBuilder: (_) => _speedOptions
                    .map(
                      (s) => PopupMenuItem<double>(
                        value: s,
                        child: Text(
                          '${s}x',
                          style: TextStyle(
                            color: s == _speed
                                ? GhostColors.neonCyan
                                : GhostColors.textPrimary,
                            fontWeight:
                                s == _speed ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: GhostColors.twilightSurface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: GhostColors.neonPurple.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    '${_speed}x',
                    style: const TextStyle(
                      color: GhostColors.neonCyan,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (!widget.isAudioOnly)
                IconButton(
                  tooltip: _fullscreen ? 'Exit Fullscreen' : 'Fullscreen',
                  onPressed: _toggleFullscreen,
                  icon: Icon(
                    _fullscreen
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _transportButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: GhostColors.deepObsidian.withValues(alpha: 0.75),
          border: Border.all(color: GhostColors.neonPurple.withValues(alpha: 0.45)),
        ),
        child: Icon(icon, color: Colors.white, size: 26),
      ),
    );
  }

  Widget _buildAudioVisualizer(bool isPlaying) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 184,
          height: 184,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: GhostColors.neonCyan, width: 2),
          ),
          child: ClipOval(
            child: widget.thumbnailUrl != null
                ? Image.network(
                    widget.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      AppConstants.mascotAsset,
                      fit: BoxFit.cover,
                    ),
                  )
                : Image.asset(AppConstants.mascotAsset, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            widget.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: GhostColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isPlaying ? 'NOW PLAYING AUDIO TRACK' : 'PAUSED',
          style: const TextStyle(
            color: GhostColors.neonCyan,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState({String? overrideMessage}) {
    final msg = overrideMessage ?? _error ?? 'Playback failed.';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: GlassCard(
        highlightGlow: true,
        borderColor: GhostColors.error.withValues(alpha: 0.55),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: GhostColors.error, size: 42),
            const SizedBox(height: 12),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: GhostColors.textPrimary,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _initPlayer,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry Preview'),
                ),
                if (widget.networkUrl != null && widget.networkUrl!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () {
                      final uri = Uri.tryParse(widget.networkUrl!);
                      if (uri != null) {
                        launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open in Browser'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoSheet(BuildContext context) {
    final val = _controller?.value;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MEDIA INFORMATION',
              style: TextStyle(
                color: GhostColors.neonCyan,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            _infoRow('Title', widget.title),
            _infoRow('Platform', widget.platform.toUpperCase()),
            _infoRow('Format', widget.format.toUpperCase()),
            _infoRow('Quality', widget.quality),
            if (val != null && val.isInitialized) ...[
              _infoRow('Duration', GhostFormatters.formatDuration(val.duration)),
              if (val.size.width > 0)
                _infoRow(
                  'Resolution',
                  '${val.size.width.toInt()} × ${val.size.height.toInt()}',
                ),
            ],
            if (widget.fileSizeBytes != null && widget.fileSizeBytes! > 0)
              _infoRow(
                  'File Size', GhostFormatters.formatBytes(widget.fileSizeBytes!)),
            if (widget.localFilePath != null)
              _infoRow('Local File', widget.localFilePath!),
            if (widget.sourceUrl != null) _infoRow('Source URL', widget.sourceUrl!),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                color: GhostColors.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: GhostColors.textPrimary, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
