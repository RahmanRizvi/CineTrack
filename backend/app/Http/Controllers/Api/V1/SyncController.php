<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\SyncService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SyncController extends Controller
{
    public function pull(Request $request, SyncService $syncService): JsonResponse
    {
        $validated = $request->validate([
            'since' => ['nullable', 'date'],
        ]);

        $payload = $syncService->pullForUser(
            $request->user(),
            $validated['since'] ?? null,
        );

        return response()->json([
            'data' => $payload,
        ]);
    }
}
