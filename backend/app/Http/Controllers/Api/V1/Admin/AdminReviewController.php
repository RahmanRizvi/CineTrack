<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Models\Review;
use App\Services\RatingAggregationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminReviewController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Review::query()->with(['user', 'movie.genres']);

        if ($search = trim((string) $request->query('search', ''))) {
            $pattern = '%'.mb_strtolower($search).'%';
            $query->where(function ($q) use ($pattern) {
                $q->whereRaw('LOWER(COALESCE(title, \'\')) LIKE ?', [$pattern])
                    ->orWhereRaw('LOWER(COALESCE(body, \'\')) LIKE ?', [$pattern])
                    ->orWhereHas('user', fn ($u) => $u->whereRaw('LOWER(name) LIKE ?', [$pattern]))
                    ->orWhereHas('movie', fn ($m) => $m->whereRaw('LOWER(title) LIKE ?', [$pattern]));
            });
        }

        $perPage = min(max((int) $request->query('per_page', 20), 1), 50);
        $paginator = $query->orderByDesc('created_at')->paginate($perPage);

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

    public function destroy(Review $review, RatingAggregationService $ratingService): JsonResponse
    {
        $movie = $review->movie;
        $review->delete();
        $summary = $movie ? $ratingService->recalculate($movie) : null;

        return response()->json([
            'message' => 'Review removed by moderator.',
            'movie_rating_summary' => $summary,
        ]);
    }
}
