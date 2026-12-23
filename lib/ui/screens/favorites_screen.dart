import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/favorite_item.dart';
import '../../data/services/app_controller.dart';
import '../widgets/glass_card.dart';
import 'media_player_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final favs = app.favorites;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SAVED VAULT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                        color: GhostColors.cyberMagenta.withValues(alpha: 0.95),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Favorites (${favs.length})',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: favs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: GlassCard(
                            padding: const EdgeInsets.all(26),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.favorite_border_rounded,
                                  size: 46,
                                  color: GhostColors.cyberMagenta
                                      .withValues(alpha: 0.75),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No favorites saved yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Tap the heart icon on any previewed or downloaded video to pin it to your Favorites vault.',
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
                        itemCount: favs.length,
                        itemBuilder: (context, i) =>
                            _buildFavoriteCard(context, app, favs[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFavoriteCard(
    BuildContext context,
    AppController app,
    FavoriteItem item,
  ) {
    final thumbUrl = app.provider.buildThumbnailUrl(item.thumbnailUrl);
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      blurBackground: false,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 78,
              height: 58,
              child: thumbUrl != null
                  ? Image.network(
                      thumbUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _fallback(),
                    )
                  : _fallback(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: GhostColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.platform.toUpperCase()} • Saved ${GhostFormatters.formatTimestamp(item.savedAt)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: GhostColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (item.localFilePath != null || item.lastMediaUrl != null)
            IconButton(
              tooltip: 'Play',
              onPressed: () {
                final streamUrl = item.lastMediaUrl != null
                    ? app.provider.buildStreamUrl(item.lastMediaUrl!, inline: true)
                    : null;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MediaPlayerScreen(
                      title: item.title,
                      platform: item.platform,
                      format: item.format,
                      quality: 'Saved',
                      localFilePath: item.localFilePath,
                      networkUrl: streamUrl,
                      sourceUrl: item.sourceUrl,
                      thumbnailUrl: thumbUrl,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.play_circle_fill_rounded,
                  color: GhostColors.neonCyan),
            ),
          IconButton(
            tooltip: 'Extract / Download Again',
            onPressed: () => app.sendUrlToDownloader(item.sourceUrl),
            icon: const Icon(Icons.download_rounded, color: GhostColors.neonPurple),
          ),
          IconButton(
            tooltip: 'Copy Source URL',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: item.sourceUrl));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Source URL copied.')),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded,
                size: 18, color: GhostColors.textSecondary),
          ),
          IconButton(
            tooltip: 'Remove Favorite',
            onPressed: () => app.removeFavorite(item.id),
            icon: const Icon(Icons.favorite_rounded,
                color: GhostColors.cyberMagenta),
          ),
        ],
      ),
    );
  }

  Widget _fallback() {
    return Container(
      decoration: const BoxDecoration(gradient: GhostColors.primaryGradient),
      child: const Icon(Icons.favorite_rounded, color: Colors.white),
    );
  }
}
