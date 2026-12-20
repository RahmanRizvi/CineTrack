<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Services\UserStatsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProfileController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        return response()->json([
            'data' => new UserResource($request->user()),
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'min:2', 'max:100'],
            'bio' => ['nullable', 'string', 'max:500'],
            'preferred_genres' => ['nullable', 'array'],
            'preferred_genres.*' => ['integer', 'exists:genres,id'],
        ]);

        $user = $request->user();
        $user->update([
            'name' => $validated['name'],
            'bio' => $validated['bio'] ?? null,
            'preferred_genres' => array_values(array_unique($validated['preferred_genres'] ?? [])),
        ]);

        return response()->json([
            'message' => 'Profile updated successfully.',
            'data' => new UserResource($user->fresh()),
        ]);
    }

    public function stats(Request $request, UserStatsService $statsService): JsonResponse
    {
        return response()->json([
            'data' => $statsService->forUser($request->user()),
        ]);
    }
}
