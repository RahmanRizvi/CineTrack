<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ReviewResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'local_id' => $this->local_id,
            'user_id' => $this->user_id,
            'movie_id' => $this->movie_id,
            'author_name' => $this->whenLoaded('user', fn () => $this->user?->name ?? 'CineTrack Member'),
            'rating' => round((float) $this->rating, 1),
            'title' => $this->title,
            'body' => $this->body,
            'movie' => new MovieResource($this->whenLoaded('movie')),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
