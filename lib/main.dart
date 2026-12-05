import 'package:dynamic_color/dynamic_color.dart';
import 'package:aradia/resources/services/download/download_manager.dart';
import 'package:aradia/resources/services/library_migration.dart';
import 'package:aradia/widgets/player_back_scope.dart';
import 'package:aradia/resources/designs/theme_notifier.dart';
import 'package:aradia/resources/designs/themes.dart';
import 'package:aradia/resources/services/chromecast_service.dart';
import 'package:aradia/screens/recommendation/recommendation_screen.dart';
import 'package:aradia/screens/setting/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:aradia/utils/book_navigation.dart';
import 'package:aradia/screens/audiobook_details/audiobook_details.dart';
import 'package:aradia/screens/audiobook_details/bloc/audiobook_details_bloc.dart';
import 'package:aradia/screens/genre_audiobooks/genre_audiobooks.dart';
import 'package:aradia/screens/home/home.dart';
import 'package:aradia/screens/search/bloc/search_bloc.dart';
import 'package:aradia/screens/search/search_audiobook.dart';
import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:aradia/utils/app_logger.dart';

import 'package:aradia/widgets/library_scaffold.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final showOnboarding = await initHive();

  await AppLogger.initialize();
  await DownloadManager().recoverInterruptedDownloads();

  final chromeCastService = ChromeCastService();
  await chromeCastService.initialize();

  final audioHandlerProvider = AudioHandlerProvider();
  final weSlideController = WeSlideController();
  final themeNotifier = ThemeNotifier();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => audioHandlerProvider),
        ChangeNotifierProvider(create: (_) => weSlideController),
        ChangeNotifierProvider(create: (_) => themeNotifier),
      ],
      child: MyApp(showOnboarding: showOnboarding),
    ),
  );

  // Initialize AFTER the first frame so UI shows immediately.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    audioHandlerProvider.initialize();
  });
}

Future<bool> initHive() async {
  final documentDir = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(documentDir.path);
  await Future.wait([
    for (final name in [
      'favourite_audiobooks_box',
      'download_status_box',
      'playing_audiobook_details_box',
      'theme_mode_box',
      'history_of_audiobook_box',
      'recommened_audiobooks_box',
      'dual_mode_box',
      'language_prefs_box',
    ])
      Hive.openBox(name),
  ]);
  await migrateSavedLibrary();
  return !Hive.box('recommened_audiobooks_box').containsKey('selectedGenres');
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.showOnboarding = false});

  final bool showOnboarding;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: widget.showOnboarding ? '/recommendation_screen' : '/home',
    onException: (_, __, router) => router.goNamed('home'),
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/home'),
      GoRoute(
        path: '/recommendation_screen',
        builder: (_, __) => const RecommendationScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => LibraryScaffold(child: child),
        routes: [
          _libraryRoute(
            path: '/home',
            name: 'home',
            builder: (_, __) => const Home(),
            routes: [
              _libraryRoute(
                path: 'settings',
                name: 'settings',
                builder: (_, __) => const Settings(),
              ),
              _libraryRoute(
                path: 'genre_audiobooks',
                name: 'genre_audiobooks',
                builder: (_, state) => GenreAudiobooksScreen(
                  genre: state.extra as String,
                ),
                requiresExtra: (extra) => extra is String && extra.isNotEmpty,
              ),
              _libraryRoute(
                path: 'audiobook-details',
                name: 'audiobook-details',
                builder: (_, state) {
                  final book = state.extra as BookDetailsArguments;
                  return BlocProvider(
                    create: (_) => AudiobookDetailsBloc(),
                    child: AudiobookDetails(
                      audiobook: book.audiobook,
                      isDownload: book.audiobook.origin == 'download',
                      isLocal: book.audiobook.origin == 'local',
                      initialFiles: book.files,
                    ),
                  );
                },
                requiresExtra: (extra) => extra is BookDetailsArguments,
              ),
              _libraryRoute(
                path: 'search',
                name: 'search',
                builder: (_, __) => const SearchAudiobook(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  GoRoute _libraryRoute({
    required String path,
    required String name,
    required GoRouterWidgetBuilder builder,
    List<RouteBase> routes = const [],
    bool Function(Object?)? requiresExtra,
  }) =>
      GoRoute(
        path: path,
        name: name,
        routes: routes,
        redirect: (_, state) =>
            requiresExtra?.call(state.extra) == false ? '/home' : null,
        builder: (context, state) =>
            PlayerBackScope(child: builder(context, state)),
      );

  bool _onNavigationNotification(NavigationNotification notification) {
    // Android has one Back callback for the activity. A notification from
    // either navigator must account for the other stack, too.
    final location = _router.routerDelegate.currentConfiguration.uri.path;
    final playerOpen = context.read<WeSlideController>().isOpened;
    SystemNavigator.setFrameworkHandlesBack(
      notification.canHandlePop ||
          _router.canPop() ||
          playerOpen ||
          location != '/home',
    );
    return true;
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeNotifier>(
      builder: (context, themeNotifier, _) {
        return MultiBlocProvider(
          providers: [BlocProvider(create: (context) => SearchBloc())],
          child: DynamicColorBuilder(
            builder: (light, dark) => MaterialApp.router(
              theme: light == null
                  ? Themes.lightTheme
                  : Themes.expressive(Brightness.light, seed: light.primary),
              darkTheme: dark == null
                  ? Themes.darkTheme
                  : Themes.expressive(Brightness.dark,
                      seed: light?.primary ?? dark.primary),
              themeMode: themeNotifier.themeMode,
              routerConfig: _router,
              onNavigationNotification: _onNavigationNotification,
              debugShowCheckedModeBanner: false,
            ),
          ),
        );
      },
    );
  }
}
