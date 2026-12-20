<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Models\Movie;
use App\Models\Review;
use App\Services\RatingAggregationService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class ReviewController extends Controller
{
    public function movieReviews(Request $request, Movie $movie): JsonResponse
    {
        $perPage = min(max((int) $request->query('per_page', 20), 1), 50);
        $paginator = Review::query()
            ->with('user')
            ->where('movie_id', $movie->id)
            ->orderByDesc('created_at')
            ->paginate($perPage);

        return response()->json([
            'data' => ReviewResource::collection($paginator->items()),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ]);
    }

    public function myReviews(Request $request): JsonResponse
    {
        $query = Review::query()
            ->with(['user', 'movie.genres'])
            ->where('user_id', $request->user()->id);

        if ($rating = $request->query('rating')) {
            $star = (int) $rating;
            $query->where('rating', '>=', $star - 0.5)
                ->where('rating', '<=', $star + 0.01);
        }

        $reviews = $query->orderByDesc('updated_at')->get();

        return response()->json([
            'data' => ReviewResource::collection($reviews),
        ]);
    }

    public function store(Request $request, Movie $movie, RatingAggregationService $ratingService): JsonResponse
    {
        $validated = $request->validate([
            'rating' => [
                'required',
                'numeric',
                'min:0.5',
                'max:5',
                function (string $attribute, mixed $value, \Closure $fail): void {
                    if (abs(fmod((float) $value * 2, 1.0)) > 0.001) {
                        $fail('The rating must be in 0.5 star increments (e.g. 3.5, 4.0).');
                    }
                },
            ],
            'title' => ['nullable', 'string', 'max:120'],
            'body' => ['nullable', 'string', 'max:2000'],
            'local_id' => ['nullable', 'string', 'max:36'],
            'client_updated_at' => ['nullable', 'date'],
        ]);

        $user = $request->user();
        $existing = Review::withTrashed()
            ->where('user_id', $user->id)
            ->where('movie_id', $movie->id)
            ->first();

        if ($existing) {
            if ($existing->trashed()) {
                $existing->restore();
            }

            $existing->update([
                'local_id' => $validated['local_id'] ?? $existing->local_id,
                'rating' => $validated['rating'],
                'title' => $validated['title'] ?? null,
                'body' => $validated['body'] ?? null,
            ]);

            $summary = $ratingService->recalculate($movie);
            $existing->load(['user', 'movie.genres']);

            return response()->json([
                'message' => 'Review saved successfully.',
                'data' => new ReviewResource($existing),
                'movie_rating_summary' => $summary,
            ], 201);
        }

        $review = Review::create([
            'user_id' => $user->id,
            'movie_id' => $movie->id,
            'local_id' => $validated['local_id'] ?? null,
            'rating' => $validated['rating'],
            'title' => $validated['title'] ?? null,
            'body' => $validated['body'] ?? null,
        ]);

        $summary = $ratingService->recalculate($movie);
        $review->load(['user', 'movie.genres']);

        return response()->json([
            'message' => 'Review submitted successfully.',
            'data' => new ReviewResource($review),
            'movie_rating_summary' => $summary,
        ], 201);
    }

    public function update(Request $request, Review $review, RatingAggregationService $ratingService): JsonResponse
    {
        Gate::authorize('update', $review);

        $validated = $request->validate([
            'rating' => [
                'required',
                'numeric',
                'min:0.5',
                'max:5',
                function (string $attribute, mixed $value, \Closure $fail): void {
                    if (abs(fmod((float) $value * 2, 1.0)) > 0.001) {
                        $fail('The rating must be in 0.5 star increments (e.g. 3.5, 4.0).');
                    }
                },
            ],
            'title' => ['nullable', 'string', 'max:120'],
            'body' => ['nullable', 'string', 'max:2000'],
            'client_updated_at' => ['nullable', 'date'],
        ]);

        if (! empty($validated['client_updated_at'])) {
            $clientTime = Carbon::parse($validated['client_updated_at'])->utc();
            if ($review->updated_at && $review->updated_at->utc()->gt($clientTime)) {
                $review->load(['user', 'movie.genres']);

                return response()->json([
                    'message' => 'Server has a newer version of this review.',
                    'error_code' => 'SYNC_CONFLICT_NEWER_SERVER',
                    'data' => new ReviewResource($review),
                ], 409);
            }
        }

        $review->update([
            'rating' => $validated['rating'],
            'title' => $validated['title'] ?? null,
            'body' => $validated['body'] ?? null,
        ]);

        $summary = $ratingService->recalculate($review->movie);
        $review->load(['user', 'movie.genres']);

        return response()->json([
            'message' => 'Review updated successfully.',
            'data' => new ReviewResource($review),
            'movie_rating_summary' => $summary,
        ]);
    }

    public function destroy(Review $review, RatingAggregationService $ratingService): JsonResponse
    {
        Gate::authorize('delete', $review);

        $movie = $review->movie;
        $review->delete();
        $summary = $movie ? $ratingService->recalculate($movie) : null;

        return response()->json([
            'message' => 'Review deleted successfully.',
            'movie_rating_summary' => $summary,
        ]);
    }
}
