import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/services/app_controller.dart';
import '../widgets/cyber_background.dart';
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
  bool _initializing = true;
  String? _error;
  bool _showControls = true;
  bool _fullscreen = false;
  double _volume = 1.0;
  double _speed = 1.0;
  Timer? _hideTimer;

  static const List<double> _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    setState(() {
      _initializing = true;
      _error = null;
    });

    VideoPlayerController? ctrl;
    try {
      if (!kIsWeb &&
          widget.localFilePath != null &&
          widget.localFilePath!.isNotEmpty) {
        ctrl = createLocalVideoController(widget.localFilePath!);
      }
      if (ctrl == null &&
          widget.networkUrl != null &&
          widget.networkUrl!.isNotEmpty) {
        ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.networkUrl!));
      }

      if (ctrl == null) {
        setState(() {
          _initializing = false;
          _error = 'No playable media file or stream URL is available.';
        });
        return;
      }

      _controller = ctrl;
      ctrl.addListener(_onPlayerUpdate);
      await ctrl.initialize();
      await ctrl.setVolume(_volume);
      await ctrl.setPlaybackSpeed(_speed);
      await ctrl.play();

      if (mounted) {
        setState(() => _initializing = false);
        _scheduleHideControls();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error =
              'Playback could not start. The stream link may have expired or the codec is unsupported on this device.\n($e)';
        });
      }
    }
  }

  void _onPlayerUpdate() {
    if (!mounted) return;
    setState(() {});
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
    if (target > dur) target = dur;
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
    if (_fullscreen && !kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    _controller?.removeListener(_onPlayerUpdate);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final ctrl = _controller;
    final initialized = ctrl != null && ctrl.value.isInitialized;
    final duration = initialized ? ctrl.value.duration : Duration.zero;
    final position = initialized ? ctrl.value.position : Duration.zero;

    return Scaffold(
      backgroundColor: Colors.black,
      body: CyberBackground(
        enableParticles: app.settings.enableParticles && !_fullscreen,
        glowIntensity: app.settings.glowIntensity,
        child: SafeArea(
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
                        const CyberLoader(size: 56, label: 'Initializing media stream...')
                      else if (_error != null)
                        _buildErrorState()
                      else if (widget.isAudioOnly)
                        _buildAudioVisualizer(initialized && ctrl.value.isPlaying)
                      else if (initialized)
                        Center(
                          child: AspectRatio(
                            aspectRatio: ctrl.value.aspectRatio > 0
                                ? ctrl.value.aspectRatio
                                : 16 / 9,
                            child: VideoPlayer(ctrl),
                          ),
                        ),

                      if (!_initializing && _error == null && initialized && _showControls)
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (_fullscreen)
                                  _buildTopBar(context, app)
                                else
                                  const SizedBox(height: 8),
                                // Center transport controls
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _transportButton(
                                      Icons.replay_10_rounded,
                                      () => _seekBy(const Duration(seconds: -10)),
                                    ),
                                    const SizedBox(width: 22),
                                    InkWell(
                                      onTap: _togglePlayPause,
                                      borderRadius: BorderRadius.circular(40),
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: GhostColors.primaryGradient,
                                          boxShadow: GhostColors.neonGlow(
                                            color: GhostColors.neonCyan,
                                            blur: 22,
                                          ),
                                        ),
                                        child: Icon(
                                          ctrl.value.isPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 38,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 22),
                                    _transportButton(
                                      Icons.forward_10_rounded,
                                      () => _seekBy(const Duration(seconds: 10)),
                                    ),
                                  ],
                                ),
                                // Bottom controls bar
                                _buildBottomControls(duration, position),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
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
              localFilePath: widget.localFilePath,
              sourceUrl: widget.sourceUrl,
            ),
            icon: const Icon(Icons.share_rounded, color: GhostColors.neonCyan),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(Duration duration, Duration position) {
    final maxMs = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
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
              // Volume toggle & mini slider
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
                width: 82,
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
              // Playback speed selector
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
                            fontWeight: s == _speed ? FontWeight.w700 : FontWeight.w500,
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
          color: GhostColors.deepObsidian.withValues(alpha: 0.7),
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
          width: 190,
          height: 190,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: GhostColors.neonGlow(
              color: isPlaying ? GhostColors.cyberMagenta : GhostColors.neonPurple,
              blur: 32,
              opacity: 0.45,
            ),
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

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: GlassCard(
        highlightGlow: true,
        borderColor: GhostColors.error.withValues(alpha: 0.55),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: GhostColors.error, size: 42),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Playback failed.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: GhostColors.textPrimary, fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _initPlayer,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry Playback'),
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
              _infoRow('File Size', GhostFormatters.formatBytes(widget.fileSizeBytes!)),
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
