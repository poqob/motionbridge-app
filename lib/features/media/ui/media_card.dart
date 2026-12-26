import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logic/media_provider.dart';

class MediaCard extends ConsumerWidget {
  const MediaCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktopMedia = ref.watch(desktopMediaProvider);
    final theme = Theme.of(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
        maxWidth: 112,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (desktopMedia.isActive && desktopMedia.title.isNotEmpty) ...[
                if (desktopMedia.artworkBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      desktopMedia.artworkBytes!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Icon(
                    Icons.music_note_rounded,
                    size: 26,
                    color: theme.colorScheme.primary,
                  ),
                const SizedBox(height: 6),
                Text(
                  desktopMedia.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (desktopMedia.artist != null)
                  Text(
                    desktopMedia.artist!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 6),
              ],
              IconButton(
                iconSize: 28,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.skip_previous_rounded),
                onPressed: () => mediaController.previous(),
              ),
              IconButton(
                iconSize: 38,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  desktopMedia.isActive && desktopMedia.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                onPressed: () {
                  if (desktopMedia.isActive && desktopMedia.isPlaying) {
                    mediaController.pause();
                  } else {
                    mediaController.play();
                  }
                },
              ),
              if (!desktopMedia.isActive)
                IconButton(
                  iconSize: 36,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.pause_rounded),
                  onPressed: () => mediaController.pause(),
                ),
              IconButton(
                iconSize: 28,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.skip_next_rounded),
                onPressed: () => mediaController.next(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
