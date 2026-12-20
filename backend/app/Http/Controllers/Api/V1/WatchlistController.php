<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\WatchlistItemResource;
use App\Models\WatchlistItem;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class WatchlistController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = WatchlistItem::query()
            ->with('movie.genres')
            ->where('user_id', $request->user()->id);

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        if ($request->boolean('favorite')) {
            $query->where('is_favorite', true);
        }

        $items = $query->orderByDesc('updated_at')->get();

        return response()->json([
            'data' => WatchlistItemResource::collection($items),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'movie_id' => ['required', 'integer', 'exists:movies,id'],
            'local_id' => ['nullable', 'string', 'max:36'],
            'status' => ['required', 'in:want_to_watch,watching,watched'],
            'priority' => ['nullable', 'in:low,medium,high'],
            'is_favorite' => ['nullable', 'boolean'],
            'personal_note' => ['nullable', 'string', 'max:1000'],
            'watched_at' => ['nullable', 'date'],
            'client_updated_at' => ['nullable', 'date'],
        ]);

        $user = $request->user();
        $existing = WatchlistItem::withTrashed()
            ->where('user_id', $user->id)
            ->where('movie_id', $validated['movie_id'])
            ->first();

        $watchedAt = $validated['watched_at']
            ?? ($validated['status'] === 'watched' ? now()->toDateString() : null);

        if ($existing) {
            if ($existing->trashed()) {
                $existing->restore();
            }

            $existing->update([
                'local_id' => $validated['local_id'] ?? $existing->local_id,
                'status' => $validated['status'],
                'priority' => $validated['priority'] ?? $existing->priority,
                'is_favorite' => $validated['is_favorite'] ?? $existing->is_favorite,
                'personal_note' => array_key_exists('personal_note', $validated) ? $validated['personal_note'] : $existing->personal_note,
                'watched_at' => $validated['status'] === 'watched' ? ($watchedAt ?? $existing->watched_at ?? now()->toDateString()) : null,
            ]);

            $existing->load('movie.genres');

            return response()->json([
                'message' => 'Watchlist item saved.',
                'data' => new WatchlistItemResource($existing),
            ], 201);
        }

        $item = WatchlistItem::create([
            'user_id' => $user->id,
            'movie_id' => $validated['movie_id'],
            'local_id' => $validated['local_id'] ?? null,
            'status' => $validated['status'],
            'priority' => $validated['priority'] ?? 'medium',
            'is_favorite' => $validated['is_favorite'] ?? false,
            'personal_note' => $validated['personal_note'] ?? null,
            'watched_at' => $watchedAt,
        ]);

        $item->load('movie.genres');

        return response()->json([
            'message' => 'Added to watchlist.',
            'data' => new WatchlistItemResource($item),
        ], 201);
    }

    public function update(Request $request, WatchlistItem $watchlistItem): JsonResponse
    {
        Gate::authorize('update', $watchlistItem);

        $validated = $request->validate([
            'status' => ['sometimes', 'in:want_to_watch,watching,watched'],
            'priority' => ['sometimes', 'in:low,medium,high'],
            'is_favorite' => ['sometimes', 'boolean'],
            'personal_note' => ['nullable', 'string', 'max:1000'],
            'watched_at' => ['nullable', 'date'],
            'client_updated_at' => ['nullable', 'date'],
        ]);

        if (! empty($validated['client_updated_at'])) {
            $clientTime = Carbon::parse($validated['client_updated_at'])->utc();
            if ($watchlistItem->updated_at && $watchlistItem->updated_at->utc()->gt($clientTime)) {
                $watchlistItem->load('movie.genres');

                return response()->json([
                    'message' => 'Server has a newer version of this watchlist item.',
                    'error_code' => 'SYNC_CONFLICT_NEWER_SERVER',
                    'data' => new WatchlistItemResource($watchlistItem),
                ], 409);
            }
        }

        $newStatus = $validated['status'] ?? $watchlistItem->status;
        $updateData = collect($validated)->except(['client_updated_at'])->all();

        if ($newStatus === 'watched' && ! array_key_exists('watched_at', $updateData) && ! $watchlistItem->watched_at) {
            $updateData['watched_at'] = now()->toDateString();
        } elseif ($newStatus !== 'watched' && array_key_exists('status', $updateData) && ! array_key_exists('watched_at', $updateData)) {
            $updateData['watched_at'] = null;
        }

        $watchlistItem->update($updateData);
        $watchlistItem->load('movie.genres');

        return response()->json([
            'message' => 'Watchlist item updated.',
            'data' => new WatchlistItemResource($watchlistItem),
        ]);
    }

    public function destroy(WatchlistItem $watchlistItem): JsonResponse
    {
        Gate::authorize('delete', $watchlistItem);
        $watchlistItem->delete();

        return response()->json(null, 204);
    }
}
