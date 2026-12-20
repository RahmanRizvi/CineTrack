<?php

namespace App\Services;

use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class UserStatsService
{
    /**
     * Compute personal entertainment analytics for a given user (PostgreSQL + MySQL compatible).
     *
     * @return array<string, mixed>
     */
    public function forUser(User $user): array
    {
        $watchlistCounts = $user->watchlistItems()
            ->selectRaw("
                SUM(CASE WHEN status = 'watched' THEN 1 ELSE 0 END) as total_watched,
                SUM(CASE WHEN status = 'want_to_watch' THEN 1 ELSE 0 END) as total_watchlist,
                SUM(CASE WHEN status = 'watching' THEN 1 ELSE 0 END) as total_watching,
                SUM(CASE WHEN is_favorite = TRUE THEN 1 ELSE 0 END) as total_favorites
            ")
            ->first();

        $totalRuntimeMinutes = (int) DB::table('watchlist_items')
            ->join('movies', 'movies.id', '=', 'watchlist_items.movie_id')
            ->where('watchlist_items.user_id', $user->id)
            ->where('watchlist_items.status', 'watched')
            ->whereNull('watchlist_items.deleted_at')
            ->whereNull('movies.deleted_at')
            ->sum('movies.runtime_minutes');

        $reviewStats = $user->reviews()
            ->selectRaw('COUNT(*) as reviews_count, COALESCE(AVG(rating), 0) as avg_rating')
            ->first();

        $collectionsCount = $user->collections()->count();

        $topGenres = DB::table('watchlist_items')
            ->join('movie_genre', 'movie_genre.movie_id', '=', 'watchlist_items.movie_id')
            ->join('genres', 'genres.id', '=', 'movie_genre.genre_id')
            ->where('watchlist_items.user_id', $user->id)
            ->where('watchlist_items.status', 'watched')
            ->whereNull('watchlist_items.deleted_at')
            ->select('genres.id', 'genres.name', DB::raw('COUNT(*) as count'))
            ->groupBy('genres.id', 'genres.name')
            ->orderByDesc('count')
            ->limit(6)
            ->get()
            ->map(fn ($row) => [
                'genre_id' => (int) $row->id,
                'genre' => $row->name,
                'count' => (int) $row->count,
            ])
            ->values()
            ->all();

        // Monthly watch counts for the last 6 months (computed portably across Postgres & MySQL)
        $startMonth = Carbon::now()->startOfMonth()->subMonths(5);
        $watchedRows = DB::table('watchlist_items')
            ->where('user_id', $user->id)
            ->where('status', 'watched')
            ->whereNull('deleted_at')
            ->select('watched_at', 'updated_at')
            ->get();

        $rawMonthly = [];
        foreach ($watchedRows as $row) {
            $dateStr = $row->watched_at ?? $row->updated_at;
            if (! $dateStr) {
                continue;
            }
            $dt = Carbon::parse($dateStr);
            if ($dt->lt($startMonth)) {
                continue;
            }
            $ym = $dt->format('Y-m');
            $rawMonthly[$ym] = ($rawMonthly[$ym] ?? 0) + 1;
        }

        $monthlyWatches = [];
        for ($i = 0; $i < 6; $i++) {
            $month = $startMonth->copy()->addMonths($i);
            $key = $month->format('Y-m');
            $monthlyWatches[] = [
                'month' => $key,
                'label' => $month->format('M'),
                'count' => (int) ($rawMonthly[$key] ?? 0),
            ];
        }

        return [
            'total_watched' => (int) ($watchlistCounts->total_watched ?? 0),
            'total_watchlist' => (int) ($watchlistCounts->total_watchlist ?? 0),
            'total_watching' => (int) ($watchlistCounts->total_watching ?? 0),
            'total_favorites' => (int) ($watchlistCounts->total_favorites ?? 0),
            'total_runtime_minutes' => $totalRuntimeMinutes,
            'average_rating_given' => round((float) ($reviewStats->avg_rating ?? 0), 2),
            'reviews_count' => (int) ($reviewStats->reviews_count ?? 0),
            'collections_count' => (int) $collectionsCount,
            'top_genres' => $topGenres,
            'monthly_watches' => $monthlyWatches,
        ];
    }
}
