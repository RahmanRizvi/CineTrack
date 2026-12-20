<?php

namespace Database\Seeders;

use App\Models\Genre;
use App\Models\Movie;
use App\Models\MovieCollection;
use App\Models\Review;
use App\Models\User;
use App\Models\WatchlistItem;
use App\Services\RatingAggregationService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class DemoUserSeeder extends Seeder
{
    public function run(): void
    {
        $ratingService = app(RatingAggregationService::class);
        $sciFiId = Genre::where('slug', 'sci-fi')->value('id');
        $thrillerId = Genre::where('slug', 'thriller')->value('id');
        $dramaId = Genre::where('slug', 'drama')->value('id');

        $admin = User::updateOrCreate(
            ['email' => 'admin@cinetrack.app'],
            [
                'name' => 'CineTrack Admin',
                'password' => 'Admin@1234',
                'role' => 'admin',
                'bio' => 'Lead catalog curator and community moderator.',
                'preferred_genres' => array_values(array_filter([$sciFiId, $dramaId])),
            ],
        );

        $member = User::updateOrCreate(
            ['email' => 'user@cinetrack.app'],
            [
                'name' => 'Alex Rivera',
                'password' => 'Password@123',
                'role' => 'user',
                'bio' => 'Film student tracking sci-fi classics, modern thrillers, and cinema releases.',
                'preferred_genres' => array_values(array_filter([$sciFiId, $thrillerId, $dramaId])),
            ],
        );

        $critic = User::updateOrCreate(
            ['email' => 'maya@cinetrack.app'],
            [
                'name' => 'Maya Lin',
                'password' => 'Password@123',
                'role' => 'user',
                'bio' => 'Weekend movie buff and animation enthusiast.',
                'preferred_genres' => array_values(array_filter([$dramaId])),
            ],
        );

        $movies = Movie::orderBy('id')->take(18)->get();
        if ($movies->isEmpty()) {
            return;
        }

        // Seed watchlist & watch history for demo member (spread across recent months for analytics chart)
        $watchedMovies = $movies->take(8);
        foreach ($watchedMovies as $i => $movie) {
            WatchlistItem::updateOrCreate(
                ['user_id' => $member->id, 'movie_id' => $movie->id],
                [
                    'local_id' => (string) Str::uuid(),
                    'status' => 'watched',
                    'priority' => $i % 2 === 0 ? 'high' : 'medium',
                    'is_favorite' => $i < 4,
                    'personal_note' => $i < 3 ? 'Rewatch-worthy cinematography and sound design.' : null,
                    'watched_at' => now()->subDays(($i * 18) + 3)->toDateString(),
                ],
            );
        }

        // Seed Want-to-Watch & Watching items
        foreach ($movies->slice(8, 6) as $i => $movie) {
            WatchlistItem::updateOrCreate(
                ['user_id' => $member->id, 'movie_id' => $movie->id],
                [
                    'local_id' => (string) Str::uuid(),
                    'status' => $i === 8 ? 'watching' : 'want_to_watch',
                    'priority' => $i < 10 ? 'high' : 'medium',
                    'is_favorite' => false,
                    'personal_note' => 'Queued for weekend watch session.',
                    'watched_at' => null,
                ],
            );
        }

        // Seed sample reviews from member, critic, and admin so aggregate ratings are realistic
        $reviewTexts = [
            [5, 'A modern masterpiece', 'Tight pacing, unforgettable score, and layered storytelling that rewards every rewatch.'],
            [5, 'Visually breathtaking', 'Every frame feels deliberate. Easily one of the finest achievements in its genre.'],
            [4, 'Gripping from start to finish', 'Superb performances and tense atmosphere, even if the middle act takes its time.'],
            [5, 'Instant classic', 'Balances emotional resonance with extraordinary technical craft.'],
            [4, 'Smart and immersive', 'Thought-provoking premise executed with confidence and restraint.'],
            [4, 'Highly recommended', 'Great character work and memorable dialogue throughout.'],
        ];

        foreach ($movies->take(12) as $i => $movie) {
            [$rating, $title, $body] = $reviewTexts[$i % count($reviewTexts)];

            if ($i < 6) {
                Review::updateOrCreate(
                    ['user_id' => $member->id, 'movie_id' => $movie->id],
                    [
                        'local_id' => (string) Str::uuid(),
                        'rating' => $rating,
                        'title' => $title,
                        'body' => $body,
                    ],
                );
            }

            Review::updateOrCreate(
                ['user_id' => $critic->id, 'movie_id' => $movie->id],
                [
                    'local_id' => (string) Str::uuid(),
                    'rating' => max(3, min(5, $rating - ($i % 2 === 0 ? 0 : 1))),
                    'title' => 'Thoughtful cinema',
                    'body' => 'Strong direction and compelling visuals make this an easy recommendation.',
                ],
            );

            if ($i < 4) {
                Review::updateOrCreate(
                    ['user_id' => $admin->id, 'movie_id' => $movie->id],
                    [
                        'local_id' => (string) Str::uuid(),
                        'rating' => 5,
                        'title' => 'Curator Pick',
                        'body' => 'Essential viewing in the CineTrack catalog.',
                    ],
                );
            }

            $ratingService->recalculate($movie);
        }

        // Seed two custom collections for Alex
        $sciFiCollection = MovieCollection::updateOrCreate(
            ['user_id' => $member->id, 'name' => 'Mind-Bending Sci-Fi'],
            [
                'local_id' => (string) Str::uuid(),
                'description' => 'Cerebral science fiction films that stay with you long after the credits roll.',
            ],
        );
        $sciFiCollection->movies()->syncWithoutDetaching(
            $movies->take(5)->pluck('id')->all()
        );

        $weekendCollection = MovieCollection::updateOrCreate(
            ['user_id' => $member->id, 'name' => 'Weekend Watch Party'],
            [
                'local_id' => (string) Str::uuid(),
                'description' => 'Crowd-pleasing thrillers and adventures for Friday night screenings.',
            ],
        );
        $weekendCollection->movies()->syncWithoutDetaching(
            $movies->slice(5, 4)->pluck('id')->all()
        );
    }
}
