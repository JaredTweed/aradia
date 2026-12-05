import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';

class BookDetailsArguments {
  const BookDetailsArguments(this.audiobook, [this.files]);

  final Audiobook audiobook;
  final List<AudiobookFile>? files;
}

void openBookDetails(BuildContext context, Audiobook book,
    [List<AudiobookFile>? files]) {
  context.read<WeSlideController>().hide();
  context.pushNamed('audiobook-details',
      extra: BookDetailsArguments(book, files));
}
