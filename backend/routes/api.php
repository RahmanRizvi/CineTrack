<?php

use App\Http\Controllers\Api\V1\Admin\AdminGenreController;
use App\Http\Controllers\Api\V1\Admin\AdminMovieController;
use App\Http\Controllers\Api\V1\Admin\AdminReviewController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CollectionController;
use App\Http\Controllers\Api\V1\GenreController;
use App\Http\Controllers\Api\V1\MovieController;
use App\Http\Controllers\Api\V1\ProfileController;
use App\Http\Controllers\Api\V1\ReviewController;
use App\Http\Controllers\Api\V1\SyncController;
use App\Http\Controllers\Api\V1\WatchlistController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    // Public authentication endpoints
    Route::post('/auth/register', [AuthController::class, 'register']);
    Route::post('/auth/login', [AuthController::class, 'login']);

    // Authenticated endpoints (Laravel Sanctum)
    Route::middleware('auth:sanctum')->group(function () {
        // Session & Profile
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);

        Route::get('/profile', [ProfileController::class, 'show']);
        Route::put('/profile', [ProfileController::class, 'update']);
        Route::get('/profile/stats', [ProfileController::class, 'stats']);

        // Catalog Discovery
        Route::get('/genres', [GenreController::class, 'index']);
        Route::get('/movies/home', [MovieController::class, 'home']);
        Route::get('/movies', [MovieController::class, 'index']);
        Route::get('/movies/{movie}', [MovieController::class, 'show']);

        // Watchlist & Watch Log CRUD
        Route::get('/watchlist', [WatchlistController::class, 'index']);
        Route::post('/watchlist', [WatchlistController::class, 'store']);
        Route::put('/watchlist/{watchlistItem}', [WatchlistController::class, 'update']);
        Route::delete('/watchlist/{watchlistItem}', [WatchlistController::class, 'destroy']);

        // Ratings & Reviews CRUD
        Route::get('/movies/{movie}/reviews', [ReviewController::class, 'movieReviews']);
        Route::post('/movies/{movie}/reviews', [ReviewController::class, 'store']);
        Route::get('/my-reviews', [ReviewController::class, 'myReviews']);
        Route::put('/reviews/{review}', [ReviewController::class, 'update']);
        Route::delete('/reviews/{review}', [ReviewController::class, 'destroy']);

        // Custom Collections CRUD
        Route::get('/collections', [CollectionController::class, 'index']);
        Route::post('/collections', [CollectionController::class, 'store']);
        Route::get('/collections/{collection}', [CollectionController::class, 'show']);
        Route::put('/collections/{collection}', [CollectionController::class, 'update']);
        Route::delete('/collections/{collection}', [CollectionController::class, 'destroy']);
        Route::post('/collections/{collection}/movies', [CollectionController::class, 'addMovie']);
        Route::delete('/collections/{collection}/movies/{movie}', [CollectionController::class, 'removeMovie']);

        // Offline Delta Synchronization
        Route::get('/sync/pull', [SyncController::class, 'pull']);

        // Administrator Catalog & Review Moderation
        Route::prefix('admin')->middleware('admin')->group(function () {
            Route::post('/movies', [AdminMovieController::class, 'store']);
            Route::put('/movies/{movie}', [AdminMovieController::class, 'update']);
            Route::delete('/movies/{movie}', [AdminMovieController::class, 'destroy']);

            Route::post('/genres', [AdminGenreController::class, 'store']);
            Route::delete('/genres/{genre}', [AdminGenreController::class, 'destroy']);

            Route::get('/reviews', [AdminReviewController::class, 'index']);
            Route::delete('/reviews/{review}', [AdminReviewController::class, 'destroy']);
        });
    });
});
