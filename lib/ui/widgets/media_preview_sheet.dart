import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/media_info.dart';
import '../../data/services/app_controller.dart';
import '../screens/media_player_screen.dart';
import 'glass_card.dart';
import 'neon_button.dart';

class MediaPreviewSheet extends StatefulWidget {
  final MediaInfo media;
  final void Function(MediaFormatItem selectedFormat) onDownload;

  const MediaPreviewSheet({
    super.key,
    required this.media,
    required this.onDownload,
  });

  @override
  State<MediaPreviewSheet> createState() => _MediaPreviewSheetState();
}

class _MediaPreviewSheetState extends State<MediaPreviewSheet> {
  late MediaFormatItem _selected;
  bool _initializedSelection = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedSelection) {
      final controller = GhostScope.of(context);
      _selected = controller.pickPreferredFormat(widget.media);
      _initializedSelection = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = GhostScope.of(context);
    final platformInfo = AppConstants.findPlatformById(widget.media.platform);
    final thumbUrl = controller.provider.buildThumbnailUrl(widget.media.thumbnailUrl);
    final isFav = controller.isFavorite(widget.media.inputUrl);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: GhostColors.neonPurple.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (platformInfo?.accentColor ?? GhostColors.neonCyan)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: (platformInfo?.accentColor ?? GhostColors.neonCyan)
                            .withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          platformInfo?.icon ?? Icons.movie_rounded,
                          size: 14,
                          color: platformInfo?.accentColor ?? GhostColors.neonCyan,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          (platformInfo?.name ?? widget.media.platform).toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: platformInfo?.accentColor ?? GhostColors.neonCyan,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: isFav ? 'Remove from Favorites' : 'Add to Favorites',
                    onPressed: () async {
                      final added =
                          await controller.toggleFavoriteFromMedia(widget.media);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              added
                                  ? 'Saved to Favorites'
                                  : 'Removed from Favorites',
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                      color: isFav ? GhostColors.cyberMagenta : GhostColors.textSecondary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: GhostColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Thumbnail & metadata card
              GlassCard(
                padding: const EdgeInsets.all(12),
                highlightGlow: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 112,
                        height: 82,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (thumbUrl != null)
                              Image.network(
                                thumbUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _fallbackThumb(),
                              )
                            else
                              _fallbackThumb(),
                            Container(
                              color: Colors.black.withValues(alpha: 0.22),
                              child: Center(
                                child: InkWell(
                                  onTap: () => _openPreviewPlayer(context, controller),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: GhostColors.deepObsidian.withValues(alpha: 0.8),
                                      border: Border.all(color: GhostColors.neonCyan),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      color: GhostColors.neonCyan,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.media.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: GhostColors.textPrimary,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              if (widget.media.author != null)
                                _metaTag(Icons.person_outline, widget.media.author!),
                              if (widget.media.duration != null)
                                _metaTag(
                                  Icons.schedule_rounded,
                                  GhostFormatters.formatDuration(widget.media.duration!),
                                ),
                              _metaTag(
                                Icons.layers_rounded,
                                '${widget.media.formats.length} stream${widget.media.formats.length == 1 ? '' : 's'} returned',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'AVAILABLE FORMATS RETURNED BY API',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                  color: GhostColors.neonCyan,
                ),
              ),
              const SizedBox(height: 10),

              ...widget.media.formats.map((fmt) {
                final selected = fmt.id == _selected.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    borderRadius: 14,
                    highlightGlow: selected,
                    borderColor: selected
                        ? GhostColors.neonCyan
                        : GhostColors.neonPurple.withValues(alpha: 0.24),
                    onTap: () => setState(() => _selected = fmt),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: (fmt.isAudio
                                    ? GhostColors.cyberMagenta
                                    : GhostColors.neonCyan)
                                .withValues(alpha: 0.16),
                          ),
                          child: Icon(
                            fmt.isAudio
                                ? Icons.headphones_rounded
                                : Icons.videocam_rounded,
                            color: fmt.isAudio
                                ? GhostColors.cyberMagenta
                                : GhostColors.neonCyan,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fmt.label,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: GhostColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  fmt.isAudio ? 'Audio-only track' : 'Video + Audio stream',
                                  fmt.format.toUpperCase(),
                                  if (fmt.fileSizeBytes != null && fmt.fileSizeBytes! > 0)
                                    GhostFormatters.formatBytes(fmt.fileSizeBytes!),
                                ].join(' • '),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: GhostColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: selected
                              ? GhostColors.neonCyan
                              : GhostColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: NeonButton(
                      label: 'Preview',
                      icon: Icons.play_circle_outline_rounded,
                      secondary: true,
                      onPressed: () => _openPreviewPlayer(context, controller),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: NeonButton(
                      label: _selected.isAudio
                          ? 'Download Audio'
                          : 'Download ${_selected.format.toUpperCase()}',
                      icon: Icons.download_rounded,
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onDownload(_selected);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPreviewPlayer(BuildContext context, AppController controller) {
    final streamUrl = controller.provider.buildStreamUrl(
      _selected.downloadUrl,
      fileName: GhostFormatters.sanitizeFilename(widget.media.title, _selected.format),
      inline: true,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MediaPlayerScreen(
          title: widget.media.title,
          platform: widget.media.platform,
          format: _selected.format,
          quality: _selected.quality,
          isAudioOnly: _selected.isAudio,
          networkUrl: streamUrl,
          sourceUrl: widget.media.inputUrl,
          thumbnailUrl: controller.provider.buildThumbnailUrl(widget.media.thumbnailUrl),
        ),
      ),
    );
  }

  Widget _fallbackThumb() {
    return Container(
      decoration: const BoxDecoration(gradient: GhostColors.primaryGradient),
      child: const Center(
        child: Icon(Icons.movie_filter_rounded, color: Colors.white70, size: 30),
      ),
    );
  }

  Widget _metaTag(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: GhostColors.textMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 11, color: GhostColors.textSecondary),
        ),
      ],
    );
  }
}
