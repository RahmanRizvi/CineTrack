<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('genres', function (Blueprint $table) {
            $table->id();
            $table->string('name', 60)->unique();
            $table->string('slug', 80)->unique();
            $table->timestamps();
        });

        Schema::create('movies', function (Blueprint $table) {
            $table->id();
            $table->string('title', 200)->index();
            $table->string('slug', 220)->unique();
            $table->text('synopsis');
            $table->unsignedSmallInteger('release_year')->index();
            $table->unsignedSmallInteger('runtime_minutes');
            $table->string('director', 150);
            $table->text('cast_summary');
            $table->string('poster_url', 500)->nullable();
            $table->string('backdrop_url', 500)->nullable();
            $table->decimal('average_rating', 3, 2)->default(0.00)->index();
            $table->unsignedInteger('reviews_count')->default(0);
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();

            $table->index('updated_at');
        });

        Schema::create('movie_genre', function (Blueprint $table) {
            $table->foreignId('movie_id')->constrained('movies')->cascadeOnDelete();
            $table->foreignId('genre_id')->constrained('genres')->cascadeOnDelete();
            $table->primary(['movie_id', 'genre_id']);
        });

        Schema::create('watchlist_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('movie_id')->constrained('movies')->cascadeOnDelete();
            $table->char('local_id', 36)->nullable()->index();
            $table->enum('status', ['want_to_watch', 'watching', 'watched'])->default('want_to_watch');
            $table->enum('priority', ['low', 'medium', 'high'])->default('medium');
            $table->boolean('is_favorite')->default(false);
            $table->text('personal_note')->nullable();
            $table->date('watched_at')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['user_id', 'movie_id']);
            $table->index(['user_id', 'status']);
            $table->index(['user_id', 'updated_at']);
        });

        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('movie_id')->constrained('movies')->cascadeOnDelete();
            $table->char('local_id', 36)->nullable()->index();
            $table->unsignedTinyInteger('rating');
            $table->string('title', 120)->nullable();
            $table->text('body')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->unique(['user_id', 'movie_id']);
            $table->index(['movie_id', 'created_at']);
            $table->index(['user_id', 'rating']);
        });

        Schema::create('collections', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->char('local_id', 36)->nullable()->index();
            $table->string('name', 120);
            $table->text('description')->nullable();
            $table->timestamps();
            $table->softDeletes();

            $table->index(['user_id', 'updated_at']);
        });

        Schema::create('collection_movie', function (Blueprint $table) {
            $table->foreignId('collection_id')->constrained('collections')->cascadeOnDelete();
            $table->foreignId('movie_id')->constrained('movies')->cascadeOnDelete();
            $table->timestamp('added_at')->useCurrent();
            $table->primary(['collection_id', 'movie_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('collection_movie');
        Schema::dropIfExists('collections');
        Schema::dropIfExists('reviews');
        Schema::dropIfExists('watchlist_items');
        Schema::dropIfExists('movie_genre');
        Schema::dropIfExists('movies');
        Schema::dropIfExists('genres');
    }
};
