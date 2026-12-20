<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class WatchlistItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'local_id' => $this->local_id,
            'user_id' => $this->user_id,
            'movie_id' => $this->movie_id,
            'status' => $this->status,
            'priority' => $this->priority,
            'is_favorite' => (bool) $this->is_favorite,
            'personal_note' => $this->personal_note,
            'watched_at' => $this->watched_at?->format('Y-m-d'),
            'movie' => new MovieResource($this->whenLoaded('movie')),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
