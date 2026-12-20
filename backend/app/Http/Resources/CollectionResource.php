<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CollectionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $moviesLoaded = $this->relationLoaded('movies');

        return [
            'id' => $this->id,
            'local_id' => $this->local_id,
            'user_id' => $this->user_id,
            'name' => $this->name,
            'description' => $this->description,
            'movies_count' => $this->movies_count ?? ($moviesLoaded ? $this->movies->count() : 0),
            'movie_ids' => $moviesLoaded ? $this->movies->pluck('id')->values()->all() : [],
            'preview_posters' => $moviesLoaded
                ? $this->movies->pluck('poster_url')->filter()->take(4)->values()->all()
                : [],
            'movies' => MovieResource::collection($this->whenLoaded('movies')),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
