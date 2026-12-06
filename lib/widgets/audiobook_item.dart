import 'package:aradia/widgets/low_and_high_image.dart';
import 'package:flutter/material.dart';
import 'package:aradia/utils/book_navigation.dart';

import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/widgets/rating_widget.dart';

class AudiobookItem extends StatelessWidget {
  final Audiobook audiobook;
  final double width;
  final double height;
  final bool squareCover;
  final void Function()? onLongPressed;

  const AudiobookItem({
    super.key,
    required this.audiobook,
    this.width = 175.0,
    this.height = 250.0,
    this.squareCover = false,
    this.onLongPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cover = LowAndHighImage(
      lowQImage: audiobook.lowQCoverImage,
      highQImage: null,
      width: width,
      height: width,
    );
    return Ink(
      width: width,
      height: height,
      child: Card(
        child: InkWell(
          onLongPress: onLongPressed,
          onTap: () => openBookDetails(context, audiobook),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (squareCover)
                AspectRatio(aspectRatio: 1, child: cover)
              else
                Expanded(child: cover),
              Padding(
                padding: const EdgeInsets.only(
                  top: 6,
                  bottom: 8,
                  left: 8,
                  right: 8,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: width,
                      child: Text(
                        audiobook.title,
                        style: Theme.of(context).textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      audiobook.author ?? 'Unknown',
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        RatingWidget(
                          rating: audiobook.rating ?? 0,
                        ),
                        Flexible(
                          child: Text(
                            audiobook.language?.isNotEmpty == true
                                ? audiobook.language!
                                : '—',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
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
}
