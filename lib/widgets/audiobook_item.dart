import 'package:aradia/widgets/low_and_high_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:aradia/resources/models/audiobook.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aradia/widgets/rating_widget.dart';

class AudiobookItem extends StatelessWidget {
  final Audiobook audiobook;
  final double width;
  final double height;
  final void Function()? onLongPressed;

  const AudiobookItem({
    super.key,
    required this.audiobook,
    this.width = 175.0,
    this.height = 250.0,
    this.onLongPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Ink(
      width: width,
      height: height,
      child: Card(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(24),
          ),
        ),
        child: InkWell(
          borderRadius: const BorderRadius.all(
            Radius.circular(24),
          ),
          splashColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
          splashFactory: InkRipple.splashFactory,
          onLongPress: onLongPressed,
          onTap: () {
            context.pushNamed(
              'audiobook-details',
              extra: {
                'audiobook': audiobook,
                'isDownload': audiobook.origin == 'download',
                'isLocal': audiobook.origin == 'local',
              },
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LowAndHighImage(
                  lowQImage: audiobook.lowQCoverImage,
                  highQImage: null,
                  width: width,
                  height: width,
                ),
              ),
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
                        style: const TextStyle(
                            fontFamily: 'serif',
                            overflow: TextOverflow.ellipsis,
                            fontSize: 15),
                        maxLines: 1,
                      ),
                    ),
                    Text(
                      audiobook.author ?? 'Unknown',
                      style: GoogleFonts.lato(
                        textStyle: const TextStyle(
                          overflow: TextOverflow.ellipsis,
                          fontSize: 12,
                        ),
                      ),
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
