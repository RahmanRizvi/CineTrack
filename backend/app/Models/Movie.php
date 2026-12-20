<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Movie extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'title',
        'slug',
        'synopsis',
        'release_year',
        'runtime_minutes',
        'director',
        'cast_summary',
        'poster_url',
        'backdrop_url',
        'average_rating',
        'reviews_count',
        'created_by',
    ];

    protected function casts(): array
    {
        return [
            'release_year' => 'integer',
            'runtime_minutes' => 'integer',
            'average_rating' => 'float',
            'reviews_count' => 'integer',
        ];
    }

    public function genres(): BelongsToMany
    {
        return $this->belongsToMany(Genre::class, 'movie_genre');
    }

    public function watchlistItems(): HasMany
    {
        return $this->hasMany(WatchlistItem::class);
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }

    public function collections(): BelongsToMany
    {
        return $this->belongsToMany(MovieCollection::class, 'collection_movie', 'movie_id', 'collection_id')
            ->withPivot('added_at');
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }
}
