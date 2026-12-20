<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\MovieResource;
use App\Models\Movie;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class AdminMovieController extends Controller
{
    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'min:1', 'max:200'],
            'synopsis' => ['required', 'string', 'min:10', 'max:4000'],
            'release_year' => ['required', 'integer', 'min:1888', 'max:2100'],
            'runtime_minutes' => ['required', 'integer', 'min:1', 'max:999'],
            'director' => ['required', 'string', 'max:150'],
            'cast_summary' => ['required', 'string', 'max:1000'],
            'poster_url' => ['nullable', 'url', 'max:500'],
            'backdrop_url' => ['nullable', 'url', 'max:500'],
            'genre_ids' => ['required', 'array', 'min:1'],
            'genre_ids.*' => ['integer', 'exists:genres,id'],
        ]);

        $baseSlug = Str::slug($validated['title'].'-'.$validated['release_year']);
        $slug = $baseSlug;
        $suffix = 1;
        while (Movie::withTrashed()->where('slug', $slug)->exists()) {
            $slug = $baseSlug.'-'.$suffix++;
        }

        $movie = Movie::create([
            'title' => $validated['title'],
            'slug' => $slug,
            'synopsis' => $validated['synopsis'],
            'release_year' => $validated['release_year'],
            'runtime_minutes' => $validated['runtime_minutes'],
            'director' => $validated['director'],
            'cast_summary' => $validated['cast_summary'],
            'poster_url' => $validated['poster_url'] ?? null,
            'backdrop_url' => $validated['backdrop_url'] ?? null,
            'created_by' => $request->user()->id,
        ]);

        $movie->genres()->sync($validated['genre_ids']);
        $movie->load('genres');

        return response()->json([
            'message' => 'Movie created successfully.',
            'data' => new MovieResource($movie),
        ], 201);
    }

    public function update(Request $request, Movie $movie): JsonResponse
    {
        $validated = $request->validate([
            'title' => ['required', 'string', 'min:1', 'max:200'],
            'synopsis' => ['required', 'string', 'min:10', 'max:4000'],
            'release_year' => ['required', 'integer', 'min:1888', 'max:2100'],
            'runtime_minutes' => ['required', 'integer', 'min:1', 'max:999'],
            'director' => ['required', 'string', 'max:150'],
            'cast_summary' => ['required', 'string', 'max:1000'],
            'poster_url' => ['nullable', 'url', 'max:500'],
            'backdrop_url' => ['nullable', 'url', 'max:500'],
            'genre_ids' => ['required', 'array', 'min:1'],
            'genre_ids.*' => ['integer', 'exists:genres,id'],
        ]);

        $movie->update([
            'title' => $validated['title'],
            'synopsis' => $validated['synopsis'],
            'release_year' => $validated['release_year'],
            'runtime_minutes' => $validated['runtime_minutes'],
            'director' => $validated['director'],
            'cast_summary' => $validated['cast_summary'],
            'poster_url' => $validated['poster_url'] ?? null,
            'backdrop_url' => $validated['backdrop_url'] ?? null,
        ]);

        $movie->genres()->sync($validated['genre_ids']);
        $movie->load('genres');

        return response()->json([
            'message' => 'Movie updated successfully.',
            'data' => new MovieResource($movie),
        ]);
    }

    public function destroy(Movie $movie): JsonResponse
    {
        $movie->delete();

        return response()->json(null, 204);
    }
}
