import 'package:aradia/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aradia/resources/archive_api.dart';
import 'package:aradia/screens/genre_audiobooks/bloc/genre_audiobooks_bloc.dart';
import 'package:aradia/widgets/audiobook_item.dart';

class GenreAudiobooksScreen extends StatelessWidget {
  final String genre;

  const GenreAudiobooksScreen({
    super.key,
    required this.genre,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GenreAudiobooksBloc(archiveApi: ArchiveApi()),
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text('${_capitalizeFirstLetter(genre)} Audiobooks'),
            bottom: const TabBar.secondary(
              tabs: [
                Tab(text: 'Popular'),
                Tab(text: 'Weekly'),
                Tab(text: 'Latest'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _AudiobookListView(
                genre: genre,
                listType: 'popular',
              ),
              _AudiobookListView(
                genre: genre,
                listType: 'popularWeekly',
              ),
              _AudiobookListView(
                genre: genre,
                listType: 'latest',
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper method to capitalize first letter
  String _capitalizeFirstLetter(String text) {
    if (text.isEmpty) return text;
    AppLogger.debug(text);
    return text[0].toUpperCase() +
        (text.length > 1 ? text.substring(1).toLowerCase() : '');
  }
}

// Audiobook List View
class _AudiobookListView extends StatefulWidget {
  final String genre;
  final String listType;

  const _AudiobookListView({
    required this.genre,
    required this.listType,
  });

  @override
  State<_AudiobookListView> createState() => _AudiobookListViewState();
}

class _AudiobookListViewState extends State<_AudiobookListView>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // Trigger initial load only if no audiobooks exist for this list type
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<GenreAudiobooksBloc>();
      if (bloc.state.getAudiobooksForListType(widget.listType).isEmpty) {
        bloc.add(
          LoadInitialAudiobooksEvent(
            genre: widget.genre,
            listType: widget.listType,
          ),
        );
      }
    });
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<GenreAudiobooksBloc>().add(
            LoadMoreAudiobooksEvent(
              genre: widget.genre,
              listType: widget.listType,
            ),
          );
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return BlocBuilder<GenreAudiobooksBloc, GenreAudiobooksState>(
        builder: (context, state) {
      final audiobooks = state.getAudiobooksForListType(widget.listType);
      final isLoading = state.isLoadingListType(widget.listType);
      final error = state.getErrorForListType(widget.listType);

      // Error state
      if (error != null) {
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Error: $error'),
            TextButton(
                onPressed: () => context.read<GenreAudiobooksBloc>().add(
                    LoadInitialAudiobooksEvent(
                        genre: widget.genre,
                        listType: widget.listType,
                        refresh: true)),
                child: const Text('Retry')),
          ]),
        );
      }

      // Initial loading
      if (audiobooks.isEmpty && isLoading) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      }

      // No audiobooks
      if (audiobooks.isEmpty) {
        return const Center(
          child: Text('No audiobooks found'),
        );
      }

      return LayoutBuilder(builder: (context, constraints) {
        const spacing = 8.0;
        final width = constraints.maxWidth - 2 * spacing;
        final columns =
            ((width + spacing) / (240 + spacing)).ceil().clamp(1, 100);
        final cardWidth = (width - (columns - 1) * spacing) / columns;
        final scaler = MediaQuery.textScalerOf(context);
        final metadataHeight =
            20 + (scaler.scale(14) + 2 * scaler.scale(12)) * 1.5;
        return GridView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(spacing),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            mainAxisExtent: cardWidth + metadataHeight,
          ),
          itemCount: audiobooks.length + (isLoading ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= audiobooks.length) {
              return const Center(child: CircularProgressIndicator());
            }
            return AudiobookItem(
              audiobook: audiobooks[index],
              squareCover: true,
            );
          },
        );
      });
    });
  }
}
