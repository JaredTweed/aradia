import 'package:aradia/widgets/local_book_editor.dart';
import 'package:aradia/resources/services/local/local_book_library.dart';
import 'package:aradia/utils/book_navigation.dart';

import 'package:flutter/material.dart';

import 'package:aradia/resources/models/local_audiobook.dart';
import 'package:aradia/resources/services/local/cover_image_service.dart';

class LocalAudiobookItem extends StatelessWidget {
  final LocalAudiobook audiobook;
  final double width;
  final double height;
  final VoidCallback? onUpdated;

  const LocalAudiobookItem({
    super.key,
    required this.audiobook,
    this.width = 175.0,
    this.height = 250.0,
    this.onUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return Ink(
      width: width,
      height: height,
      child: Card(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          splashColor: Theme.of(context).colorScheme.primary,
          onLongPress: () => _showEditDialog(context),
          onTap: () => _openDetails(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
                child: _buildCoverImage(),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 8, right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: width,
                      child: Text(
                        audiobook.title,
                        style: TextStyle(
                          overflow: TextOverflow.ellipsis,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                      ),
                    ),
                    Text(
                      audiobook.author,
                      style: TextStyle(
                        overflow: TextOverflow.ellipsis,
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.audiotrack,
                                size: 14,
                                color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              '${audiobook.audioFiles.length} files',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (audiobook.totalDuration != null)
                          Text(
                            audiobook.formattedDuration,
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverImage() {
    return FutureBuilder<String?>(
      future: resolveCoverForLocal(audiobook),
      builder: (context, snapshot) {
        final v = snapshot.data;
        if (v != null && v.isNotEmpty) {
          return Image(
            image: coverProvider(v),
            width: width,
            height: width,
            fit: BoxFit.cover,
            errorBuilder: (context, _, __) => _buildPlaceholderCover(context),
          );
        }
        return _buildPlaceholderCover(context);
      },
    );
  }

  Widget _buildPlaceholderCover(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: width,
      color: colors.primaryContainer,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.headphones, size: 48, color: colors.onPrimaryContainer),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              audiobook.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: colors.onPrimaryContainer,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context) {
    showDialog(
      useRootNavigator: false,
      context: context,
      builder: (context) => LocalBookEditor(
        audiobook: audiobook,
        onUpdated: onUpdated,
      ),
    );
  }

  Future<void> _openDetails(BuildContext context) async {
    try {
      final book = await LocalBookLibrary.audiobook(audiobook);
      if (context.mounted) openBookDetails(context, book);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Could not open this book: $error")));
      }
    }
  }
}
