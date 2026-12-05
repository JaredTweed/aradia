import 'package:aradia/screens/search/bloc/search_bloc.dart';
import 'package:aradia/widgets/library_search_field.dart';
import 'package:aradia/widgets/low_and_high_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SearchAudiobook extends StatefulWidget {
  const SearchAudiobook({super.key});
  @override
  State<SearchAudiobook> createState() => _SearchAudiobookState();
}

class _SearchAudiobookState extends State<SearchAudiobook> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  late final SearchBloc _bloc;
  String _filter = 'title';
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<SearchBloc>();
    final previous = RegExp(r'^(title|creator|subject):\((.*)\)$')
        .firstMatch(_bloc.lastQuery ?? '');
    if (previous != null) {
      _filter = previous[1]!;
      _searchController.text = previous[2]!.replaceAll(' OR ', ', ');
    }
    _scrollController.addListener(_loadMore);
  }

  void _loadMore() {
    if (!_scrollController.hasClients ||
        _loadingMore ||
        _scrollController.position.extentAfter > 300) {
      return;
    }
    final state = _bloc.state;
    if (state is SearchSuccess &&
        state.audiobooks.isNotEmpty &&
        state.hasMore) {
      setState(() => _loadingMore = true);
      _bloc.add(EventLoadMoreResults(_bloc.lastQuery ?? ''));
    }
  }

  void _submit(String value) {
    FocusScope.of(context).unfocus();
    final terms = value
        .split(',')
        .map((term) => term.trim())
        .where((term) => term.isNotEmpty)
        .toList();
    if (terms.isEmpty) return;
    setState(() => _loadingMore = false);
    _bloc.add(EventSearchIconClicked('$_filter:(${terms.join(' OR ')})'));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        titleSpacing: 0,
        title: LibrarySearchField(
            controller: _searchController,
            autofocus: true,
            onSubmitted: _submit,
            hint:
                'Search by ${_filter == 'creator' ? 'author' : _filter == 'subject' ? 'genre' : 'title'}'),
        actions: const [SizedBox(width: 16)],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'title',
                      label: Text('Title'),
                      icon: Icon(Icons.book_outlined)),
                  ButtonSegment(
                      value: 'creator',
                      label: Text('Author'),
                      icon: Icon(Icons.person_outline)),
                  ButtonSegment(
                      value: 'subject',
                      label: Text('Genre'),
                      icon: Icon(Icons.category_outlined)),
                ],
                selected: {_filter},
                showSelectedIcon: false,
                onSelectionChanged: (selected) {
                  setState(() => _filter = selected.single);
                  if (_searchController.text.trim().isNotEmpty) {
                    _submit(_searchController.text);
                  }
                },
              )),
        ),
        Expanded(
            child: BlocConsumer<SearchBloc, SearchState>(
          listener: (context, state) {
            if (state is SearchLoading ||
                state is SearchSuccess ||
                state is SearchFailure) {
              setState(() => _loadingMore = false);
            }
            final error = state is SearchFailure
                ? state.errorMessage
                : state is SearchSuccess
                    ? state.error
                    : null;
            if (error != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(error)));
            }
          },
          builder: (context, state) {
            if (state is SearchLoading && !_loadingMore) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is SearchFailure) {
              return Center(
                  child: TextButton.icon(
                      onPressed: () => _submit(_searchController.text),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry search')));
            }
            if (state is! SearchSuccess) {
              return Center(
                  child: Text('Find your next listen',
                      style: theme.textTheme.headlineSmall));
            }
            if (state.audiobooks.isEmpty) {
              return const Center(
                  child: Text('No audiobooks found. Try another search.'));
            }
            return ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: state.audiobooks.length + (_loadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == state.audiobooks.length) {
                  return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()));
                }
                final book = state.audiobooks[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: LowAndHighImage(
                            lowQImage: book.lowQCoverImage,
                            highQImage: null,
                            width: 64,
                            height: 64)),
                    title: Text(book.title,
                        style:
                            const TextStyle(fontFamily: 'serif', fontSize: 18)),
                    subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(book.author ?? 'Unknown author',
                            style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant))),
                    onTap: () => context.pushNamed('audiobook-details', extra: {
                      'audiobook': book,
                      'isDownload': false,
                      'isLocal': false,
                    }),
                  ),
                );
              },
            );
          },
        )),
      ]),
    );
  }
}
