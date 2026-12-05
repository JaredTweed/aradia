import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/home_constants.dart';

class GenreGrid extends StatelessWidget {
  final List<String> genres;

  const GenreGrid({
    super.key,
    required this.genres,
  });

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: HomeConstants.genreGridCrossAxisCount,
        mainAxisSpacing: HomeConstants.genreGridSpacing,
        crossAxisSpacing: HomeConstants.genreGridSpacing,
        childAspectRatio: HomeConstants.genreGridChildAspectRatio,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => _buildGenreChip(context, genres[index]),
        childCount: genres.length,
      ),
    );
  }

  Widget _buildGenreChip(BuildContext context, String genre) {
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          context.pushNamed('genre_audiobooks', extra: genre);
        },
        child: Container(
          alignment: Alignment.center,
          child: Text(
            genre,
            style: GoogleFonts.lato(
              color: Theme.of(context).colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
