import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/network/connectivity_provider.dart';
import 'core/providers/core_providers.dart';
import 'core/routing/app_router.dart';
import 'core/sync/sync_manager.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/viewmodels/auth_viewmodel.dart';
import 'features/collections/viewmodels/collections_viewmodel.dart';
import 'features/home/viewmodels/home_viewmodel.dart';
import 'features/insights_profile/viewmodels/insights_profile_viewmodel.dart';
import 'features/reviews/viewmodels/my_reviews_viewmodel.dart';
import 'features/watchlist/viewmodels/watchlist_viewmodel.dart';

class CineTrackApp extends ConsumerWidget {
  const CineTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Automatically flush offline sync queue whenever connectivity restores
    ref.listen<bool>(isOnlineProvider, (prev, next) {
      final auth = ref.read(authViewModelProvider);
      if (prev == false && next == true && auth.isAuthenticated) {
        ref
            .read(syncManagerProvider.notifier)
            .syncNow(currentUserId: auth.user?.id)
            .then((ok) {
          if (ok) {
            ref.invalidate(homeViewModelProvider);
            ref.invalidate(watchlistViewModelProvider);
            ref.invalidate(collectionsViewModelProvider);
            ref.invalidate(myReviewsViewModelProvider);
            ref.invalidate(insightsProfileViewModelProvider);
          }
        });
      }
    });

    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authViewModelProvider);

    if (!auth.isInitialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'CineTrack',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        home: const _CleanSplashLoader(),
      );
    }

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'CineTrack',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}

class _CleanSplashLoader extends StatefulWidget {
  const _CleanSplashLoader();

  @override
  State<_CleanSplashLoader> createState() => _CleanSplashLoaderState();
}

class _CleanSplashLoaderState extends State<_CleanSplashLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepCtrl;

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _sweepCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Image.asset(
                  'assets/images/app_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'CINETRACK',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 4.5,
              ),
            ),
            const SizedBox(height: 26),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 140,
                height: 2,
                color: Colors.white.withValues(alpha: 0.12),
                child: AnimatedBuilder(
                  animation: _sweepCtrl,
                  builder: (_, _) {
                    final alignX = -1.6 + (_sweepCtrl.value * 3.2);
                    return Align(
                      alignment: Alignment(alignX, 0),
                      child: Container(
                        width: 58,
                        height: 2,
                        color: Colors.white,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
