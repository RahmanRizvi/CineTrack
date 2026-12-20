import 'package:cinetrack/core/theme/app_theme.dart';
import 'package:cinetrack/core/widgets/shared_widgets.dart';
import 'package:cinetrack/data/models/movie_model.dart';
import 'package:cinetrack/features/auth/screens/login_screen.dart';
import 'package:cinetrack/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAuthViewModel extends AuthViewModel {
  @override
  AuthState build() => const AuthState(isInitialized: true);
}

void main() {
  testWidgets('LoginScreen renders clean cinema Sign In UI without technical clutter',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_StubAuthViewModel.new),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const LoginScreen(),
        ),
      ),
    );

    expect(find.text('CINETRACK'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Need help?'), findsOneWidget);
    expect(find.text('Sign up now.'), findsOneWidget);

    // Ensure no demo/admin buttons or internal database names leak on login
    expect(find.text('Member'), findsNothing);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Offline Ready'), findsNothing);
  });

  testWidgets('MoviePosterCard renders title, year, runtime, and rating badge',
      (WidgetTester tester) async {
    var tapped = false;
    const movie = MovieModel(
      id: 1,
      title: 'Interstellar',
      slug: 'interstellar-2014',
      synopsis: 'Space exploration epic.',
      releaseYear: 2014,
      runtimeMinutes: 169,
      director: 'Christopher Nolan',
      castSummary: 'Matthew McConaughey',
      averageRating: 4.9,
      reviewsCount: 5,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Center(
            child: MoviePosterCard(
              movie: movie,
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Interstellar'), findsWidgets);
    expect(find.text('2014 · 2h 49m'), findsOneWidget);
    expect(find.text('4.9'), findsOneWidget);

    await tester.tap(find.byType(MoviePosterCard));
    expect(tapped, isTrue);
  });
}
