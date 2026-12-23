import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/download_task.dart';
import '../../data/services/app_controller.dart';
import '../widgets/glass_card.dart';
import 'media_player_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _platformFilter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final query = _searchCtrl.text.trim().toLowerCase();

    final items = app.downloads.tasks.where((task) {
      if (_platformFilter != 'all' &&
          task.platform.toLowerCase() != _platformFilter) {
        return false;
      }
      if (query.isNotEmpty &&
          !task.title.toLowerCase().contains(query) &&
          !task.sourceUrl.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MEDIA ARCHIVE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.8,
                                  color: GhostColors.neonCyan.withValues(alpha: 0.9),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Download History',
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                            ],
                          ),
                        ),
                        if (app.downloads.tasks.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear History',
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Clear Download History?'),
                                  content: const Text(
                                    'This removes completed/failed entries from History.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                          backgroundColor: GhostColors.error),
                                      onPressed: () => Navigator.pop(context, true),
                                      child: const Text('Clear'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                await app.downloads.clearHistory(deleteFiles: false);
                              }
                            },
                            icon: const Icon(Icons.delete_sweep_rounded,
                                color: GhostColors.textSecondary),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search by title or URL...',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: GhostColors.neonCyan),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              )
                            : null,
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
                    _platformChip('all', 'All'),
                    ...AppConstants.supportedPlatforms.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _platformChip(p.id, p.name),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: GlassCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 46,
                                  color: GhostColors.neonPurple.withValues(alpha: 0.7),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'No matching history',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Your downloaded videos and audio tracks appear here automatically.',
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
                        itemCount: items.length,
                        itemBuilder: (context, i) =>
                            _buildHistoryTile(context, app, items[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _platformChip(String id, String label) {
    final active = _platformFilter == id;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => setState(() => _platformFilter = id),
      selectedColor: GhostColors.neonPurple.withValues(alpha: 0.32),
      backgroundColor: GhostColors.twilightSurface.withValues(alpha: 0.75),
      side: BorderSide(
        color: active
            ? GhostColors.neonCyan
            : GhostColors.neonPurple.withValues(alpha: 0.28),
      ),
      labelStyle: TextStyle(
        color: active ? GhostColors.textPrimary : GhostColors.textSecondary,
        fontSize: 12,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }

  Widget _buildHistoryTile(
    BuildContext context,
    AppController app,
    DownloadTask task,
  ) {
    final thumbUrl = app.provider.buildThumbnailUrl(task.thumbnailUrl);
    final isFav = app.isFavorite(task.sourceUrl);
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      blurBackground: false,
      onTap: () => _play(context, app, task),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 70,
              height: 52,
              child: thumbUrl != null
                  ? Image.network(
                      thumbUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _fallback(task.isAudio),
                    )
                  : _fallback(task.isAudio),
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
                Text(
                  '${task.platform.toUpperCase()} • ${task.format.toUpperCase()} • '
                  '${GhostFormatters.formatBytes(task.downloadedBytes)} • '
                  '${GhostFormatters.formatTimestamp(task.createdAt)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: GhostColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            color: GhostColors.elevatedCard,
            icon: const Icon(Icons.more_vert_rounded, color: GhostColors.textSecondary),
            onSelected: (action) async {
              switch (action) {
                case 'play':
                  _play(context, app, task);
                  break;
                case 'redownload':
                  app.sendUrlToDownloader(task.sourceUrl);
                  break;
                case 'share':
                  await app.downloads.shareTask(task);
                  break;
                case 'fav':
                  await app.toggleFavoriteFromTask(task);
                  break;
                case 'delete':
                  await app.downloads.deleteTask(task.id, deleteLocalFile: true);
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'play', child: Text('Play Media')),
              const PopupMenuItem(value: 'redownload', child: Text('Re-extract URL')),
              const PopupMenuItem(value: 'share', child: Text('Share')),
              PopupMenuItem(
                value: 'fav',
                child: Text(isFav ? 'Remove Favorite' : 'Add to Favorites'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete', style: TextStyle(color: GhostColors.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _play(BuildContext context, AppController app, DownloadTask task) {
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

  Widget _fallback(bool isAudio) {
    return Container(
      decoration: const BoxDecoration(gradient: GhostColors.primaryGradient),
      child: Icon(
        isAudio ? Icons.music_note_rounded : Icons.movie_rounded,
        color: Colors.white,
      ),
    );
  }
}
