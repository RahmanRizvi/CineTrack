<?php

namespace App\Services;

use App\Http\Resources\CollectionResource;
use App\Http\Resources\GenreResource;
use App\Http\Resources\MovieResource;
use App\Http\Resources\ReviewResource;
use App\Http\Resources\WatchlistItemResource;
use App\Models\Genre;
use App\Models\Movie;
use App\Models\MovieCollection;
use App\Models\Review;
use App\Models\User;
use App\Models\WatchlistItem;
use Carbon\Carbon;

class SyncService
{
    /**
     * Pull delta updates for the authenticated user since an optional UTC timestamp.
     *
     * @return array<string, mixed>
     */
    public function pullForUser(User $user, ?string $since = null): array
    {
        $sinceCarbon = $since ? Carbon::parse($since)->utc() : null;
        $serverTime = Carbon::now('UTC')->toIso8601String();

        $genres = Genre::query()->orderBy('name')->get();

        $moviesQuery = Movie::query()->with('genres');
        if ($sinceCarbon) {
            $moviesQuery->where('updated_at', '>=', $sinceCarbon);
        }
        $movies = $moviesQuery->orderBy('id')->get();

        $deletedMovieIds = $sinceCarbon
            ? Movie::onlyTrashed()->where('deleted_at', '>=', $sinceCarbon)->pluck('id')->all()
            : [];

        $watchlistQuery = WatchlistItem::query()
            ->where('user_id', $user->id);
        if ($sinceCarbon) {
            $watchlistQuery->where('updated_at', '>=', $sinceCarbon);
        }
        $watchlistItems = $watchlistQuery->get();

        $deletedWatchlistIds = $sinceCarbon
            ? WatchlistItem::onlyTrashed()
                ->where('user_id', $user->id)
                ->where('deleted_at', '>=', $sinceCarbon)
                ->pluck('id')
                ->all()
            : [];

        $reviewsQuery = Review::query()
            ->with('user')
            ->where('user_id', $user->id);
        if ($sinceCarbon) {
            $reviewsQuery->where('updated_at', '>=', $sinceCarbon);
        }
        $myReviews = $reviewsQuery->get();

        $deletedReviewIds = $sinceCarbon
            ? Review::onlyTrashed()
                ->where('user_id', $user->id)
                ->where('deleted_at', '>=', $sinceCarbon)
                ->pluck('id')
                ->all()
            : [];

        $collectionsQuery = MovieCollection::query()
            ->with('movies')
            ->withCount('movies')
            ->where('user_id', $user->id);
        if ($sinceCarbon) {
            $collectionsQuery->where('updated_at', '>=', $sinceCarbon);
        }
        $collections = $collectionsQuery->get();

        $deletedCollectionIds = $sinceCarbon
            ? MovieCollection::onlyTrashed()
                ->where('user_id', $user->id)
                ->where('deleted_at', '>=', $sinceCarbon)
                ->pluck('id')
                ->all()
            : [];

        return [
            'server_time' => $serverTime,
            'genres' => GenreResource::collection($genres),
            'movies' => MovieResource::collection($movies),
            'deleted_movie_ids' => $deletedMovieIds,
            'watchlist_items' => WatchlistItemResource::collection($watchlistItems),
            'deleted_watchlist_ids' => $deletedWatchlistIds,
            'my_reviews' => ReviewResource::collection($myReviews),
            'deleted_review_ids' => $deletedReviewIds,
            'collections' => CollectionResource::collection($collections),
            'deleted_collection_ids' => $deletedCollectionIds,
        ];
    }
}
