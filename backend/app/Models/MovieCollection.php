<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class MovieCollection extends Model
{
    use SoftDeletes;

    protected $table = 'collections';

    protected $fillable = [
        'user_id',
        'local_id',
        'name',
        'description',
    ];

    protected function casts(): array
    {
        return [
            'user_id' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function movies(): BelongsToMany
    {
        return $this->belongsToMany(Movie::class, 'collection_movie', 'collection_id', 'movie_id')
            ->withPivot('added_at');
    }
}
