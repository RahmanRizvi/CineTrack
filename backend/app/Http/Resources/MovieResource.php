<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MovieResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'slug' => $this->slug,
            'synopsis' => $this->synopsis,
            'release_year' => (int) $this->release_year,
            'runtime_minutes' => (int) $this->runtime_minutes,
            'director' => $this->director,
            'cast_summary' => $this->cast_summary,
            'poster_url' => $this->poster_url,
            'backdrop_url' => $this->backdrop_url,
            'average_rating' => round((float) $this->average_rating, 2),
            'reviews_count' => (int) $this->reviews_count,
            'genres' => GenreResource::collection($this->whenLoaded('genres')),
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
        ];
    }
}
