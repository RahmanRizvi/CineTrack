<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureUserIsAdmin
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if (! $user || ! $user->isAdmin()) {
            return response()->json([
                'message' => 'Administrator privileges are required for this action.',
                'error_code' => 'FORBIDDEN_ADMIN_ONLY',
            ], 403);
        }

        return $next($request);
    }
}
