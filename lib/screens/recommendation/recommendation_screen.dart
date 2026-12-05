import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:go_router/go_router.dart';

class RecommendationScreen extends StatefulWidget {
  const RecommendationScreen({super.key});

  @override
  State<RecommendationScreen> createState() => _RecommendationScreenState();
}

class _RecommendationScreenState extends State<RecommendationScreen> {
  final Map<String, List<String>> genresMap = {
    "Childrens": [
      'Childrens',
      'Animals & Nature',
      'Action & Adventure',
      'Myths & Legends',
      'Fairy Tales',
      'Bedtime Stories',
      'Princess',
      'Magic',
      'Friendship',
      'Fairies',
      'Unicorns',
      'Dragons',
      'Cartoons',
      'Superheroes',
      'Pirates',
      'Dinosaurs',
      'Drawing',
      'Coloring',
      'Dolls',
    ],
    "Crime & Thriller": [
      'Crime',
      'Mystery',
      'Detective',
      'Suspense',
      'Thriller',
      'True Crime'
    ],
    "Culture & Heritage": [
      'Culture',
      'Heritage',
      'History',
      'Biography',
      'Religion',
      'Philosophy',
      'Spirituality'
    ],
    "Fantasy & Sci-Fi": [
      'Fantasy',
      'Science Fiction',
      'Dystopian',
      'Time Travel',
      'Superhero'
    ],
    "Health & Wellness": [
      'Diet',
      'Nutrition',
      'Exercise',
      'Fitness',
      'Mental Health',
      'Self-Help',
      'Personal Development'
    ],
    "History & Politics": [
      'History',
      'Politic',
      'World History',
      'Political Science',
      'Military History',
      'Historical Fiction',
      'Historical Romance'
    ],
    "Horror": [
      'Horror',
      'Gothic',
      'Supernatural',
      'Psychological',
      'Monsters',
      'Zombies'
    ],
    "Humor": [
      'Humor',
      'Satire',
      'Parody',
      'Comedy',
      'Jokes',
      'Puns',
    ],
    "Lifestyle": [
      'Fashion',
      'Beauty',
      'Home & Garden',
      'Crafts',
      'Travel',
      'Food',
      'Cooking',
      'Baking',
    ],
    "Love & Romance": [
      'Love',
      'Romance',
      'Erotica',
      'Shakespeare',
      'Romantic Comedy',
      'Romantic Suspense'
    ],
    "Mystery & Suspense": [
      'Mystery',
      'Suspense',
      'Thriller',
      'Spy Thriller',
      'Cozy Mystery',
      'Police Procedural',
      'Psychological Thriller',
      'Legal Thriller',
      'Medical Thriller'
    ],
    "Non-Fiction": [
      'Biography',
      'Memoir',
      'Self-Help',
      'History',
      'Science',
      'Business',
      'Health',
      'Cooking',
      'Travel',
      'Art',
      'Crafts',
    ],
    "Science & Technology": [
      'Science',
      'Technology',
      'Engineering',
      'Mathematics',
      'Astronomy',
      'Chemistry',
      'Space',
      'Physics',
      'Biology',
      'Computer',
      'Programming',
    ],
    "Sports & Outdoors": [
      'Sports',
      'Outdoors',
      'Fitness',
      'Exercise',
      'Yoga',
      'Running',
      'Cycling',
      'Swimming',
      'Golf',
      'Tennis',
      'Skiing',
      'Snowboarding',
      'Skating',
      'Surfing',
      'Camping',
      'Hiking',
      'Fishing',
      'Hunting',
      'Football',
      'Basketball',
      'Baseball',
      'Soccer'
    ],
  };

  Set<String> selectedGenres = {};

  // Save selected genres to Hive
  bool _finishing = false;

  Future<void> _finishOnboarding(Iterable<String> genres) async {
    if (_finishing) return;
    _finishing = true;
    try {
      await Hive.box('recommened_audiobooks_box')
          .put('selectedGenres', genres.toList());
      if (mounted) context.goNamed('home');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save your choices. Try again.')),
      );
    } finally {
      _finishing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _finishOnboarding(selectedGenres);
        },
        child: Scaffold(
            body: SafeArea(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: ListView(children: [
                          Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(24, 32, 24, 20),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Your next great listen',
                                        style: theme.textTheme.headlineLarge),
                                    const SizedBox(height: 12),
                                    Text(
                                        'Choose at least 3 genres to personalize your experience.',
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant)),
                                  ])),
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 24),
                              child: Column(children: [
                                for (final category in genresMap.entries)
                                  ExpansionTile(
                                    key: PageStorageKey(category.key),
                                    title: Text(category.key),
                                    childrenPadding: const EdgeInsets.fromLTRB(
                                        12, 0, 12, 12),
                                    children: [
                                      Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            for (final genre in category.value)
                                              FilterChip(
                                                label: Text(genre),
                                                selected: selectedGenres
                                                    .contains(genre),
                                                onSelected: (selected) =>
                                                    setState(() {
                                                  if (selected) {
                                                    selectedGenres.add(genre);
                                                  } else {
                                                    selectedGenres
                                                        .remove(genre);
                                                  }
                                                }),
                                              ),
                                          ]),
                                    ],
                                  ),
                              ])),
                          Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (selectedGenres.isNotEmpty) ...[
                                      Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                              'Selected genres (${selectedGenres.length})',
                                              style:
                                                  theme.textTheme.titleLarge)),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                          height: 56,
                                          child: ListView.separated(
                                              scrollDirection: Axis.horizontal,
                                              itemCount: selectedGenres.length,
                                              separatorBuilder: (_, __) =>
                                                  const SizedBox(width: 8),
                                              itemBuilder: (context, index) {
                                                final genre = selectedGenres
                                                    .elementAt(index);
                                                return InputChip(
                                                    label: Text(genre),
                                                    onDeleted: () => setState(
                                                        () => selectedGenres
                                                            .remove(genre)));
                                              })),
                                      const SizedBox(height: 12),
                                    ],
                                    SizedBox(
                                        width: double.infinity,
                                        child: FilledButton(
                                          onPressed: selectedGenres.length < 3
                                              ? null
                                              : () => _finishOnboarding(
                                                  selectedGenres),
                                          child: Text(selectedGenres.length >= 3
                                              ? 'Continue to library'
                                              : 'Select ${3 - selectedGenres.length} more genre${selectedGenres.length == 2 ? '' : 's'}'),
                                        )),
                                  ])),
                        ]))))));
  }
}
