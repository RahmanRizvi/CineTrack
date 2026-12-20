<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\CollectionResource;
use App\Models\Movie;
use App\Models\MovieCollection;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class CollectionController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $collections = MovieCollection::query()
            ->with('movies.genres')
            ->withCount('movies')
            ->where('user_id', $request->user()->id)
            ->orderByDesc('updated_at')
            ->get();

        return response()->json([
            'data' => CollectionResource::collection($collections),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'min:1', 'max:120'],
            'description' => ['nullable', 'string', 'max:1000'],
            'local_id' => ['nullable', 'string', 'max:36'],
            'client_updated_at' => ['nullable', 'date'],
        ]);

        $user = $request->user();

        if (! empty($validated['local_id'])) {
            $existing = MovieCollection::withTrashed()
                ->where('user_id', $user->id)
                ->where('local_id', $validated['local_id'])
                ->first();

            if ($existing) {
                if ($existing->trashed()) {
                    $existing->restore();
                }
                $existing->update([
                    'name' => $validated['name'],
                    'description' => $validated['description'] ?? null,
                ]);
                $existing->load('movies.genres')->loadCount('movies');

                return response()->json([
                    'message' => 'Collection saved.',
                    'data' => new CollectionResource($existing),
                ], 201);
            }
        }

        $collection = MovieCollection::create([
            'user_id' => $user->id,
            'local_id' => $validated['local_id'] ?? null,
            'name' => $validated['name'],
            'description' => $validated['description'] ?? null,
        ]);

        $collection->load('movies.genres')->loadCount('movies');

        return response()->json([
            'message' => 'Collection created successfully.',
            'data' => new CollectionResource($collection),
        ], 201);
    }

    public function show(MovieCollection $collection): JsonResponse
    {
        Gate::authorize('view', $collection);
        $collection->load('movies.genres')->loadCount('movies');

        return response()->json([
            'data' => new CollectionResource($collection),
        ]);
    }

    public function update(Request $request, MovieCollection $collection): JsonResponse
    {
        Gate::authorize('update', $collection);

        $validated = $request->validate([
            'name' => ['required', 'string', 'min:1', 'max:120'],
            'description' => ['nullable', 'string', 'max:1000'],
            'client_updated_at' => ['nullable', 'date'],
        ]);

        if (! empty($validated['client_updated_at'])) {
            $clientTime = Carbon::parse($validated['client_updated_at'])->utc();
            if ($collection->updated_at && $collection->updated_at->utc()->gt($clientTime)) {
                $collection->load('movies.genres')->loadCount('movies');

                return response()->json([
                    'message' => 'Server has a newer version of this collection.',
                    'error_code' => 'SYNC_CONFLICT_NEWER_SERVER',
                    'data' => new CollectionResource($collection),
                ], 409);
            }
        }

        $collection->update([
            'name' => $validated['name'],
            'description' => $validated['description'] ?? null,
        ]);

        $collection->load('movies.genres')->loadCount('movies');

        return response()->json([
            'message' => 'Collection updated successfully.',
            'data' => new CollectionResource($collection),
        ]);
    }

    public function destroy(MovieCollection $collection): JsonResponse
    {
        Gate::authorize('delete', $collection);
        $collection->delete();

        return response()->json(null, 204);
    }

    public function addMovie(Request $request, MovieCollection $collection): JsonResponse
    {
        Gate::authorize('update', $collection);

        $validated = $request->validate([
            'movie_id' => ['required', 'integer', 'exists:movies,id'],
        ]);

        $collection->movies()->syncWithoutDetaching([
            $validated['movie_id'] => ['added_at' => now()],
        ]);
        $collection->touch();
        $collection->load('movies.genres')->loadCount('movies');

        return response()->json([
            'message' => 'Movie added to collection.',
            'data' => new CollectionResource($collection),
        ]);
    }

    public function removeMovie(MovieCollection $collection, Movie $movie): JsonResponse
    {
        Gate::authorize('update', $collection);

        $collection->movies()->detach($movie->id);
        $collection->touch();
        $collection->load('movies.genres')->loadCount('movies');

        return response()->json([
            'message' => 'Movie removed from collection.',
            'data' => new CollectionResource($collection),
        ]);
    }
}
