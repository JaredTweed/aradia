import 'package:aradia/resources/services/download/download_manager.dart';
import 'package:aradia/resources/services/library_migration.dart';
import 'package:aradia/widgets/player_back_scope.dart';
import 'package:aradia/resources/designs/theme_notifier.dart';
import 'package:aradia/resources/designs/themes.dart';
import 'package:aradia/resources/services/chromecast_service.dart';
import 'package:aradia/screens/recommendation/recommendation_screen.dart';
import 'package:aradia/screens/setting/settings.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:aradia/resources/models/audiobook.dart';
import 'package:aradia/resources/models/audiobook_file.dart';
import 'package:aradia/screens/audiobook_details/audiobook_details.dart';
import 'package:aradia/screens/audiobook_details/bloc/audiobook_details_bloc.dart';
import 'package:aradia/screens/genre_audiobooks/genre_audiobooks.dart';
import 'package:aradia/screens/home/home.dart';
import 'package:aradia/screens/search/bloc/search_bloc.dart';
import 'package:aradia/screens/search/search_audiobook.dart';
import 'package:aradia/resources/services/audio_handler_provider.dart';
import 'package:aradia/utils/app_logger.dart';

import 'package:aradia/widgets/scaffold_with_nav_bar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:we_slide/we_slide.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts are bundled: startup must never fetch fonts from third-party servers.
  GoogleFonts.config.allowRuntimeFetching = false;

  await initHive();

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
      child: const MyApp(),
    ),
  );

  // Initialize AFTER the first frame so UI shows immediately.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    audioHandlerProvider.initialize();
  });

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}

int isRecommendScreen = 0;

Future<void> initHive() async {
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
  Box recommendedAudiobooksBox = Hive.box('recommened_audiobooks_box');

  isRecommendScreen = recommendedAudiobooksBox.isEmpty ? 1 : 0;
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _sectionNavigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Create router once per app, using isRecommendScreen set by initHive().
  late final GoRouter _router = _buildRouter();

  GoRouter _buildRouter() {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation:
          isRecommendScreen == 1 ? '/recommendation_screen' : '/home',
      routes: [
        GoRoute(
          path: '/recommendation_screen',
          name: 'recommendation_screen',
          builder: (context, state) => const PopScope(
            canPop: false,
            child: RecommendationScreen(),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              ScaffoldWithNavBar(navigationShell),
          branches: [
            StatefulShellBranch(
              navigatorKey: _sectionNavigatorKey,
              routes: [
                GoRoute(
                  path: '/home',
                  name: 'home',
                  builder: (context, state) =>
                      const PlayerBackScope(child: Home()),
                  routes: [
                    GoRoute(
                      path: 'settings',
                      name: 'settings',
                      builder: (context, state) =>
                          const PlayerBackScope(child: Settings()),
                    ),
                    GoRoute(
                      path: 'genre_audiobooks',
                      name: 'genre_audiobooks',
                      builder: (context, state) {
                        return PlayerBackScope(
                          child: GenreAudiobooksScreen(
                            genre: state.extra as String,
                          ),
                        );
                      },
                    ),
                    GoRoute(
                      path: 'audiobook-details',
                      name: 'audiobook-details',
                      builder: (context, state) {
                        final extras = state.extra as Map<String, dynamic>;
                        final audiobook = extras['audiobook'] as Audiobook;
                        final isDownload =
                            extras['isDownload'] as bool? ?? false;
                        final isLocal = extras['isLocal'] as bool? ?? false;
                        return BlocProvider(
                          create: (_) => AudiobookDetailsBloc(),
                          child: PlayerBackScope(
                            child: AudiobookDetails(
                              audiobook: audiobook,
                              isDownload: isDownload,
                              isLocal: isLocal,
                              initialFiles:
                                  extras['files'] as List<AudiobookFile>?,
                            ),
                          ),
                        );
                      },
                    ),
                    GoRoute(
                      path: 'search',
                      name: 'search',
                      builder: (context, state) =>
                          const PlayerBackScope(child: SearchAudiobook()),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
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
          child: MaterialApp.router(
            theme: Themes.lightTheme,
            darkTheme: Themes.darkTheme,
            themeMode: themeNotifier.themeMode,
            routerConfig: _router,
            debugShowCheckedModeBanner: false,
          ),
        );
      },
    );
  }
}
