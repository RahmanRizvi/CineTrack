<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class WatchlistItem extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'user_id',
        'movie_id',
        'local_id',
        'status',
        'priority',
        'is_favorite',
        'personal_note',
        'watched_at',
    ];

    protected function casts(): array
    {
        return [
            'movie_id' => 'integer',
            'user_id' => 'integer',
            'is_favorite' => 'boolean',
            'watched_at' => 'date:Y-m-d',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function movie(): BelongsTo
    {
        return $this->belongsTo(Movie::class);
    }
}
