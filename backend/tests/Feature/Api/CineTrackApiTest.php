<?php

namespace Tests\Feature\Api;

use App\Models\Genre;
use App\Models\Movie;
use App\Models\Review;
use App\Models\User;
use App\Models\WatchlistItem;
use Database\Seeders\GenreSeeder;
use Database\Seeders\MovieSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CineTrackApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(GenreSeeder::class);
        $this->seed(MovieSeeder::class);
    }

    public function test_user_can_register_login_fetch_me_and_logout(): void
    {
        $registerResponse = $this->postJson('/api/v1/auth/register', [
            'name' => 'Test Cinephile',
            'email' => 'cinephile@example.com',
            'password' => 'Secret@123',
            'password_confirmation' => 'Secret@123',
        ]);

        $registerResponse->assertStatus(201)
            ->assertJsonPath('data.user.email', 'cinephile@example.com')
            ->assertJsonPath('data.user.role', 'user')
            ->assertJsonStructure(['data' => ['user', 'token']]);

        $loginResponse = $this->postJson('/api/v1/auth/login', [
            'email' => 'cinephile@example.com',
            'password' => 'Secret@123',
        ]);

        $loginResponse->assertStatus(200);
        $token = $loginResponse->json('data.token');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson('/api/v1/auth/me')
            ->assertStatus(200)
            ->assertJsonPath('data.email', 'cinephile@example.com');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson('/api/v1/auth/logout')
            ->assertStatus(200);
    }

    public function test_unauthenticated_requests_are_rejected(): void
    {
        $this->getJson('/api/v1/movies')->assertStatus(401);
        $this->getJson('/api/v1/watchlist')->assertStatus(401);
        $this->getJson('/api/v1/collections')->assertStatus(401);
    }

    public function test_catalog_browse_search_filter_home_and_detail(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $sciFi = Genre::where('slug', 'sci-fi')->firstOrFail();

        $this->getJson('/api/v1/movies?search=Inception')
            ->assertStatus(200)
            ->assertJsonPath('data.0.title', 'Inception');

        $this->getJson("/api/v1/movies?genre_id={$sciFi->id}&per_page=5")
            ->assertStatus(200)
            ->assertJsonPath('meta.per_page', 5);

        $this->getJson('/api/v1/movies/home')
            ->assertStatus(200)
            ->assertJsonStructure(['data' => ['featured', 'top_rated', 'recently_added', 'up_next']]);

        $movie = Movie::where('title', 'Inception')->firstOrFail();
        $this->getJson("/api/v1/movies/{$movie->id}")
            ->assertStatus(200)
            ->assertJsonPath('data.title', 'Inception')
            ->assertJsonStructure(['data' => ['genres', 'user_watchlist', 'user_review', 'recent_reviews']]);
    }

    public function test_watchlist_full_crud_conflict_resolution_and_soft_delete_recreate(): void
    {
        $user = User::factory()->create();
        $otherUser = User::factory()->create();
        $movie = Movie::firstOrFail();

        Sanctum::actingAs($user);

        $localId = (string) Str::uuid();
        $createRes = $this->postJson('/api/v1/watchlist', [
            'movie_id' => $movie->id,
            'local_id' => $localId,
            'status' => 'want_to_watch',
            'priority' => 'high',
            'personal_note' => 'Watch on IMAX.',
        ]);

        $createRes->assertStatus(201)
            ->assertJsonPath('data.status', 'want_to_watch')
            ->assertJsonPath('data.priority', 'high');

        $itemId = $createRes->json('data.id');

        // Update to watched
        $this->putJson("/api/v1/watchlist/{$itemId}", [
            'status' => 'watched',
            'is_favorite' => true,
            'watched_at' => '2026-12-10',
        ])->assertStatus(200)
            ->assertJsonPath('data.status', 'watched')
            ->assertJsonPath('data.is_favorite', true);

        // Stale client_updated_at triggers 409 LWW conflict with server version
        $this->putJson("/api/v1/watchlist/{$itemId}", [
            'status' => 'want_to_watch',
            'client_updated_at' => '2020-01-01T00:00:00Z',
        ])->assertStatus(409)
            ->assertJsonPath('error_code', 'SYNC_CONFLICT_NEWER_SERVER');

        // Another user cannot modify or delete
        Sanctum::actingAs($otherUser);
        $this->putJson("/api/v1/watchlist/{$itemId}", ['status' => 'watching'])->assertStatus(403);
        $this->deleteJson("/api/v1/watchlist/{$itemId}")->assertStatus(403);

        // Owner deletes and re-adds same movie cleanly (restores soft-deleted unique row)
        Sanctum::actingAs($user);
        $this->deleteJson("/api/v1/watchlist/{$itemId}")->assertStatus(204);

        $this->postJson('/api/v1/watchlist', [
            'movie_id' => $movie->id,
            'status' => 'watching',
        ])->assertStatus(201)
            ->assertJsonPath('data.status', 'watching');
    }

    public function test_reviews_crud_recalculates_movie_average_rating(): void
    {
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();
        $movie = Movie::firstOrFail();

        Sanctum::actingAs($user1);
        $res1 = $this->postJson("/api/v1/movies/{$movie->id}/reviews", [
            'rating' => 5,
            'title' => 'Incredible',
            'body' => 'Loved every minute.',
        ]);
        $res1->assertStatus(201)
            ->assertJsonPath('movie_rating_summary.average_rating', 5)
            ->assertJsonPath('movie_rating_summary.reviews_count', 1);

        $reviewId = $res1->json('data.id');

        Sanctum::actingAs($user2);
        $this->postJson("/api/v1/movies/{$movie->id}/reviews", [
            'rating' => 3,
            'title' => 'Solid',
            'body' => 'Good pacing.',
        ])->assertStatus(201)
            ->assertJsonPath('movie_rating_summary.average_rating', 4)
            ->assertJsonPath('movie_rating_summary.reviews_count', 2);

        // User 1 updates rating from 5 to 4.5 -> average becomes 3.75
        Sanctum::actingAs($user1);
        $this->putJson("/api/v1/reviews/{$reviewId}", [
            'rating' => 4.3,
        ])->assertStatus(422);

        $this->putJson("/api/v1/reviews/{$reviewId}", [
            'rating' => 4.5,
            'title' => 'Great',
            'body' => 'Still very strong on rewatch.',
        ])->assertStatus(200)
            ->assertJsonPath('movie_rating_summary.average_rating', 3.75);

        $this->getJson('/api/v1/my-reviews?rating=5')
            ->assertStatus(200)
            ->assertJsonCount(1, 'data');

        // Delete review -> average becomes 3.0
        $this->deleteJson("/api/v1/reviews/{$reviewId}")
            ->assertStatus(200)
            ->assertJsonPath('movie_rating_summary.average_rating', 3)
            ->assertJsonPath('movie_rating_summary.reviews_count', 1);
    }

    public function test_custom_collections_crud_and_movie_membership(): void
    {
        $user = User::factory()->create();
        $movie = Movie::firstOrFail();
        Sanctum::actingAs($user);

        $createRes = $this->postJson('/api/v1/collections', [
            'name' => 'Weekend Thrillers',
            'description' => 'Top picks for Friday night.',
            'local_id' => (string) Str::uuid(),
        ]);
        $createRes->assertStatus(201)->assertJsonPath('data.name', 'Weekend Thrillers');
        $collectionId = $createRes->json('data.id');

        $this->postJson("/api/v1/collections/{$collectionId}/movies", [
            'movie_id' => $movie->id,
        ])->assertStatus(200)
            ->assertJsonPath('data.movies_count', 1);

        $this->putJson("/api/v1/collections/{$collectionId}", [
            'name' => 'Friday Thrillers',
            'description' => 'Updated list',
        ])->assertStatus(200)
            ->assertJsonPath('data.name', 'Friday Thrillers');

        $this->deleteJson("/api/v1/collections/{$collectionId}/movies/{$movie->id}")
            ->assertStatus(200)
            ->assertJsonPath('data.movies_count', 0);

        $this->deleteJson("/api/v1/collections/{$collectionId}")
            ->assertStatus(204);
    }

    public function test_profile_stats_and_delta_sync_pull(): void
    {
        $user = User::factory()->create();
        $movie = Movie::firstOrFail();
        Sanctum::actingAs($user);

        WatchlistItem::create([
            'user_id' => $user->id,
            'movie_id' => $movie->id,
            'status' => 'watched',
            'is_favorite' => true,
            'watched_at' => now()->toDateString(),
        ]);

        Review::create([
            'user_id' => $user->id,
            'movie_id' => $movie->id,
            'rating' => 5,
            'title' => 'Superb',
        ]);

        $this->getJson('/api/v1/profile/stats')
            ->assertStatus(200)
            ->assertJsonPath('data.total_watched', 1)
            ->assertJsonPath('data.total_favorites', 1)
            ->assertJsonPath('data.total_runtime_minutes', $movie->runtime_minutes)
            ->assertJsonPath('data.reviews_count', 1);

        $this->getJson('/api/v1/sync/pull')
            ->assertStatus(200)
            ->assertJsonStructure([
                'data' => [
                    'server_time',
                    'genres',
                    'movies',
                    'watchlist_items',
                    'my_reviews',
                    'collections',
                ],
            ]);
    }

    public function test_admin_rbac_catalog_crud_and_review_moderation(): void
    {
        $regularUser = User::factory()->create(['role' => 'user']);
        $admin = User::factory()->create(['role' => 'admin']);
        $genre = Genre::firstOrFail();
        $movie = Movie::firstOrFail();

        $review = Review::create([
            'user_id' => $regularUser->id,
            'movie_id' => $movie->id,
            'rating' => 1,
            'title' => 'Spam',
            'body' => 'Inappropriate content',
        ]);

        // Standard user is blocked from admin endpoints
        Sanctum::actingAs($regularUser);
        $this->postJson('/api/v1/admin/movies', ['title' => 'Unauthorized'])->assertStatus(403);
        $this->getJson('/api/v1/admin/reviews')->assertStatus(403);

        // Admin creates, updates, deletes a movie and moderates review
        Sanctum::actingAs($admin);
        $created = $this->postJson('/api/v1/admin/movies', [
            'title' => 'CineTrack Original',
            'synopsis' => 'A gripping documentary about modern cinema architecture and design.',
            'release_year' => 2026,
            'runtime_minutes' => 118,
            'director' => 'Jane Doe',
            'cast_summary' => 'Actor A, Actor B',
            'genre_ids' => [$genre->id],
        ]);
        $created->assertStatus(201)->assertJsonPath('data.title', 'CineTrack Original');
        $newMovieId = $created->json('data.id');

        $this->putJson("/api/v1/admin/movies/{$newMovieId}", [
            'title' => 'CineTrack Original: Director Cut',
            'synopsis' => 'An extended documentary about modern cinema architecture and design.',
            'release_year' => 2026,
            'runtime_minutes' => 132,
            'director' => 'Jane Doe',
            'cast_summary' => 'Actor A, Actor B, Actor C',
            'genre_ids' => [$genre->id],
        ])->assertStatus(200)
            ->assertJsonPath('data.runtime_minutes', 132);

        $this->deleteJson("/api/v1/admin/movies/{$newMovieId}")->assertStatus(204);

        $this->getJson('/api/v1/admin/reviews')->assertStatus(200);
        $this->deleteJson("/api/v1/admin/reviews/{$review->id}")
            ->assertStatus(200)
            ->assertJsonPath('message', 'Review removed by moderator.');
    }
}
