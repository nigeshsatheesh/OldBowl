import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'l10n/generated/app_localizations.dart';
import 'state/locale_provider.dart';
import 'theme/tokens.dart';
import 'features/gallery/gallery_screen.dart';
import 'features/home/home_screen.dart';
import 'features/recipe_detail/recipe_detail_screen.dart';
import 'features/welcome/welcome_screen.dart';
import 'widgets/bowly_button.dart';
import 'widgets/lang_toggle.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

GoRouter _createRouter() => GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(path: '/', redirect: (context, state) => '/welcome'),
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/add',
      builder: (context, state) {
        final strings = AppLocalizations.of(context)!;
        return _DestinationPlaceholderScreen(
          title: strings.routeAddTitle,
          message: strings.routePlaceholderMessage,
        );
      },
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) {
        final strings = AppLocalizations.of(context)!;
        return _DestinationPlaceholderScreen(
          title: strings.routeSettingsTitle,
          message: strings.routePlaceholderMessage,
        );
      },
    ),
    GoRoute(
      path: '/mix',
      builder: (context, state) {
        final strings = AppLocalizations.of(context)!;
        return _DestinationPlaceholderScreen(
          title: strings.mixRecipes,
          message: strings.routePlaceholderMessage,
        );
      },
    ),
    GoRoute(
      path: '/review/:id',
      builder: (context, state) {
        final strings = AppLocalizations.of(context)!;
        return _DestinationPlaceholderScreen(
          title: strings.routeReviewTitle,
          message: strings.routePlaceholderMessage,
        );
      },
    ),
    GoRoute(
      path: '/recipe/:id',
      builder: (context, state) =>
          RecipeDetailScreen(recipeId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/cook/:id',
      builder: (context, state) {
        final strings = AppLocalizations.of(context)!;
        return _DestinationPlaceholderScreen(
          title: strings.routeCookTitle,
          message: strings.routePlaceholderMessage,
        );
      },
    ),
    GoRoute(
      path: '/chat/:id',
      builder: (context, state) {
        final strings = AppLocalizations.of(context)!;
        return _DestinationPlaceholderScreen(
          title: strings.routeChatTitle,
          message: strings.routePlaceholderMessage,
        );
      },
    ),
    GoRoute(
      path: '/gallery',
      builder: (context, state) => const GalleryScreen(),
    ),
  ],
);

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final GoRouter _router = _createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: obTheme(locale),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: _router,
    );
  }
}

class _DestinationPlaceholderScreen extends ConsumerWidget {
  const _DestinationPlaceholderScreen({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: LangToggle(
                  locale: Localizations.localeOf(context),
                  onChanged: ref.read(localeProvider.notifier).setLanguage,
                ),
              ),
              const Spacer(),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              BowlyButton(
                label: strings.routeBackHome,
                variant: BowlyButtonVariant.secondary,
                onPressed: () => context.go('/home'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
