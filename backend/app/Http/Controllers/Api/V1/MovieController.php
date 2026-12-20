<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\MovieResource;
use App\Http\Resources\ReviewResource;
use App\Http\Resources\WatchlistItemResource;
use App\Models\Movie;
use App\Models\Review;
use App\Models\WatchlistItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MovieController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Movie::query()->with('genres');

        if ($search = trim((string) $request->query('search', ''))) {
            $pattern = '%'.mb_strtolower($search).'%';
            $query->where(function ($q) use ($pattern) {
                $q->whereRaw('LOWER(title) LIKE ?', [$pattern])
                    ->orWhereRaw('LOWER(director) LIKE ?', [$pattern])
                    ->orWhereRaw('LOWER(cast_summary) LIKE ?', [$pattern]);
            });
        }

        if ($genreId = $request->query('genre_id')) {
            $query->whereHas('genres', fn ($q) => $q->where('genres.id', (int) $genreId));
        }

        if ($yearFrom = $request->query('year_from')) {
            $query->where('release_year', '>=', (int) $yearFrom);
        }

        if ($yearTo = $request->query('year_to')) {
            $query->where('release_year', '<=', (int) $yearTo);
        }

        if ($minRating = $request->query('min_rating')) {
            $query->where('average_rating', '>=', (float) $minRating);
        }

        $sort = $request->query('sort', 'rating_desc');
        match ($sort) {
            'year_desc' => $query->orderByDesc('release_year')->orderByDesc('average_rating'),
            'year_asc' => $query->orderBy('release_year')->orderBy('title'),
            'newest' => $query->orderByDesc('created_at'),
            'title_asc' => $query->orderBy('title'),
            default => $query->orderByDesc('average_rating')->orderByDesc('reviews_count')->orderByDesc('release_year'),
        };

        $perPage = min(max((int) $request->query('per_page', 20), 1), 50);
        $paginator = $query->paginate($perPage);

        return response()->json([
            'data' => MovieResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }

    public function home(Request $request): JsonResponse
    {
        $user = $request->user();

        $featured = Movie::query()
            ->with('genres')
            ->orderByDesc('average_rating')
            ->orderByDesc('reviews_count')
            ->limit(6)
            ->get();

        $topRated = Movie::query()
            ->with('genres')
            ->orderByDesc('average_rating')
            ->orderByDesc('release_year')
            ->limit(12)
            ->get();

        $recentlyAdded = Movie::query()
            ->with('genres')
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->limit(12)
            ->get();

        $upNext = WatchlistItem::query()
            ->with('movie.genres')
            ->where('user_id', $user->id)
            ->whereIn('status', ['want_to_watch', 'watching'])
            ->orderByRaw("CASE priority WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END")
            ->orderByDesc('updated_at')
            ->limit(10)
            ->get();

        return response()->json([
            'data' => [
                'featured' => MovieResource::collection($featured),
                'top_rated' => MovieResource::collection($topRated),
                'recently_added' => MovieResource::collection($recentlyAdded),
                'up_next' => WatchlistItemResource::collection($upNext),
            ],
        ]);
    }

    public function show(Request $request, Movie $movie): JsonResponse
    {
        $movie->load('genres');
        $user = $request->user();

        $userWatchlist = WatchlistItem::query()
            ->where('user_id', $user->id)
            ->where('movie_id', $movie->id)
            ->first();

        $userReview = Review::query()
            ->with('user')
            ->where('user_id', $user->id)
            ->where('movie_id', $movie->id)
            ->first();

        $recentReviews = Review::query()
            ->with('user')
            ->where('movie_id', $movie->id)
            ->orderByRaw('CASE WHEN user_id = ? THEN 0 ELSE 1 END', [$user->id])
            ->orderByDesc('created_at')
            ->limit(15)
            ->get();

        return response()->json([
            'data' => array_merge(
                (new MovieResource($movie))->resolve($request),
                [
                    'user_watchlist' => $userWatchlist ? (new WatchlistItemResource($userWatchlist))->resolve($request) : null,
                    'user_review' => $userReview ? (new ReviewResource($userReview))->resolve($request) : null,
                    'recent_reviews' => ReviewResource::collection($recentReviews)->resolve($request),
                ]
            ),
        ]);
    }
}
