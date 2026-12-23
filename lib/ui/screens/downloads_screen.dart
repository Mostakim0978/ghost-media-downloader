import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/download_task.dart';
import '../../data/services/app_controller.dart';
import '../widgets/cyber_loader.dart';
import '../widgets/glass_card.dart';
import 'media_player_screen.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final dm = app.downloads;

    final List<DownloadTask> filtered = switch (_filter) {
      'active' => dm.activeTasks,
      'completed' => dm.completedTasks,
      'failed' => dm.failedTasks,
      _ => dm.tasks,
    };

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DOWNLOAD QUEUE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                              color: GhostColors.neonCyan.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Downloads & Files',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    if (dm.tasks.any((t) => !t.isActive))
                      TextButton.icon(
                        onPressed: () => _confirmClear(context, app),
                        icon: const Icon(Icons.cleaning_services_rounded,
                            size: 16, color: GhostColors.textSecondary),
                        label: const Text(
                          'Clear Done',
                          style: TextStyle(color: GhostColors.textSecondary),
                        ),
                      ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    _chip('all', 'All (${dm.tasks.length})'),
                    const SizedBox(width: 8),
                    _chip('active', 'Active (${dm.activeTasks.length})'),
                    const SizedBox(width: 8),
                    _chip('completed', 'Completed (${dm.completedTasks.length})'),
                    const SizedBox(width: 8),
                    _chip('failed', 'Failed (${dm.failedTasks.length})'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: GlassCard(
                            padding: const EdgeInsets.all(26),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.download_for_offline_outlined,
                                  size: 46,
                                  color: GhostColors.neonPurple.withValues(alpha: 0.7),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Queue is empty',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: GhostColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Start a download from the Home tab or Built-in Browser to monitor progress and manage files here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: GhostColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 108),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) =>
                            _buildTaskCard(context, app, filtered[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String key, String label) {
    final active = _filter == key;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => setState(() => _filter = key),
      selectedColor: GhostColors.neonPurple.withValues(alpha: 0.32),
      backgroundColor: GhostColors.twilightSurface.withValues(alpha: 0.75),
      side: BorderSide(
        color: active
            ? GhostColors.neonCyan
            : GhostColors.neonPurple.withValues(alpha: 0.28),
      ),
      labelStyle: TextStyle(
        color: active ? GhostColors.textPrimary : GhostColors.textSecondary,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        fontSize: 12,
      ),
    );
  }

  Widget _buildTaskCard(
    BuildContext context,
    AppController app,
    DownloadTask task,
  ) {
    final dm = app.downloads;
    final thumbUrl = app.provider.buildThumbnailUrl(task.thumbnailUrl);
    final isFav = app.isFavorite(task.sourceUrl);

    final statusColor = switch (task.status) {
      DownloadStatus.completed => GhostColors.success,
      DownloadStatus.downloading => GhostColors.neonCyan,
      DownloadStatus.queued => GhostColors.neonPurple,
      DownloadStatus.paused => GhostColors.warning,
      DownloadStatus.failed || DownloadStatus.cancelled => GhostColors.error,
    };

    final percentText = task.progress != null
        ? '${(task.progress! * 100).toStringAsFixed(0)}%'
        : (task.status == DownloadStatus.downloading ? 'Streaming...' : '');

    final sizeLine = task.totalBytes != null && task.totalBytes! > 0
        ? '${GhostFormatters.formatBytes(task.downloadedBytes)} / ${GhostFormatters.formatBytes(task.totalBytes!)}'
        : GhostFormatters.formatBytes(task.downloadedBytes);

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      highlightGlow: task.status == DownloadStatus.downloading,
      blurBackground: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 80,
                  height: 58,
                  child: thumbUrl != null
                      ? Image.network(
                          thumbUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _fallbackThumb(task.isAudio),
                        )
                      : _fallbackThumb(task.isAudio),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: GhostColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            task.status.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: statusColor,
                            ),
                          ),
                        ),
                        Text(
                          '${task.platform.toUpperCase()} • ${task.quality} • ${task.format.toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: GhostColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (task.status == DownloadStatus.downloading ||
              task.status == DownloadStatus.paused ||
              task.status == DownloadStatus.queued) ...[
            const SizedBox(height: 12),
            NeonProgressBar(
              value: task.status == DownloadStatus.queued ? null : task.progress,
              color: task.status == DownloadStatus.paused
                  ? GhostColors.warning
                  : GhostColors.neonCyan,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  sizeLine,
                  style: const TextStyle(
                      fontSize: 11.5, color: GhostColors.textSecondary),
                ),
                const Spacer(),
                if (task.status == DownloadStatus.downloading &&
                    task.speedBytesPerSecond > 0)
                  Text(
                    '${GhostFormatters.formatSpeed(task.speedBytesPerSecond)}  •  ',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: GhostColors.neonCyan,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                Text(
                  percentText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: GhostColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
          if (task.errorMessage != null && task.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              task.errorMessage!,
              style: const TextStyle(fontSize: 12, color: GhostColors.error),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (task.status == DownloadStatus.completed) ...[
                _actionChip(
                  icon: Icons.play_arrow_rounded,
                  label: 'Play',
                  color: GhostColors.neonCyan,
                  onTap: () => _openPlayer(context, app, task),
                ),
                const SizedBox(width: 8),
                _actionChip(
                  icon: Icons.share_rounded,
                  label: 'Share',
                  color: GhostColors.neonPurple,
                  onTap: () => dm.shareTask(task),
                ),
                if (task.savedToGallery) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: GhostColors.success.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: GhostColors.success.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo_library_rounded,
                            size: 14, color: GhostColors.success),
                        SizedBox(width: 4),
                        Text(
                          'Gallery',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: GhostColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (task.localFilePath != null) ...[
                  const SizedBox(width: 8),
                  _actionChip(
                    icon: Icons.photo_library_outlined,
                    label: 'To Gallery',
                    color: GhostColors.success,
                    onTap: () async {
                      final res = await dm.saveTaskToGallery(task);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.saved
                                  ? 'Saved to ${res.location ?? 'Gallery'}!'
                                  : (res.error ??
                                      'Could not save to Gallery — check Photos permission in Settings.'),
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
              if (task.status == DownloadStatus.downloading &&
                  dm.supportsPauseResume &&
                  task.supportsResume) ...[
                _actionChip(
                  icon: Icons.pause_rounded,
                  label: 'Pause',
                  color: GhostColors.warning,
                  onTap: () => dm.pauseTask(task.id),
                ),
                const SizedBox(width: 8),
              ],
              if (task.status == DownloadStatus.paused) ...[
                _actionChip(
                  icon: Icons.play_arrow_rounded,
                  label: 'Resume',
                  color: GhostColors.neonCyan,
                  onTap: () => dm.resumeTask(task.id),
                ),
                const SizedBox(width: 8),
              ],
              if (task.isActive) ...[
                _actionChip(
                  icon: Icons.close_rounded,
                  label: 'Cancel',
                  color: GhostColors.error,
                  onTap: () => dm.cancelTask(task.id),
                ),
                const SizedBox(width: 8),
              ],
              if (task.status == DownloadStatus.failed ||
                  task.status == DownloadStatus.cancelled) ...[
                _actionChip(
                  icon: Icons.refresh_rounded,
                  label: 'Retry',
                  color: GhostColors.neonCyan,
                  onTap: () => dm.retryTask(task.id),
                ),
                const SizedBox(width: 8),
              ],
              const Spacer(),
              IconButton(
                tooltip: isFav ? 'Remove Favorite' : 'Favorite',
                onPressed: () => app.toggleFavoriteFromTask(task),
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                  size: 20,
                  color: isFav ? GhostColors.cyberMagenta : GhostColors.textMuted,
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(context, app, task),
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 20, color: GhostColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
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

  Future<void> _confirmDelete(
    BuildContext context,
    AppController app,
    DownloadTask task,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Download?'),
        content: Text(
          task.localFilePath != null
              ? 'This will remove "${task.title}" and delete the downloaded file from device storage.'
              : 'Remove "${task.title}" from your downloads list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: GhostColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await app.downloads.deleteTask(task.id, deleteLocalFile: true);
    }
  }

  Future<void> _confirmClear(BuildContext context, AppController app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Finished Items?'),
        content: const Text(
          'Removes completed, failed, and cancelled items from the list (downloaded files remain on disk).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await app.downloads.clearHistory(deleteFiles: false);
    }
  }

  Widget _fallbackThumb(bool isAudio) {
    return Container(
      decoration: const BoxDecoration(gradient: GhostColors.primaryGradient),
      child: Icon(
        isAudio ? Icons.headphones_rounded : Icons.movie_rounded,
        color: Colors.white,
      ),
    );
  }
}
