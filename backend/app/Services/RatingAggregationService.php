<?php

namespace App\Services;

use App\Models\Movie;

class RatingAggregationService
{
    /**
     * Recalculate and persist denormalized rating metrics for a movie.
     *
     * @return array{movie_id: int, average_rating: float, reviews_count: int}
     */
    public function recalculate(Movie $movie): array
    {
        $stats = $movie->reviews()
            ->selectRaw('COUNT(*) as total_count, COALESCE(AVG(rating), 0) as avg_rating')
            ->first();

        $count = (int) ($stats->total_count ?? 0);
        $avg = $count > 0 ? round((float) $stats->avg_rating, 2) : 0.0;

        $movie->forceFill([
            'average_rating' => $avg,
            'reviews_count' => $count,
        ])->save();

        return [
            'movie_id' => $movie->id,
            'average_rating' => $avg,
            'reviews_count' => $count,
        ];
    }
}
