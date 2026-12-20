<?php

namespace App\Policies;

use App\Models\MovieCollection;
use App\Models\User;

class MovieCollectionPolicy
{
    public function view(User $user, MovieCollection $collection): bool
    {
        return $user->id === $collection->user_id;
    }

    public function update(User $user, MovieCollection $collection): bool
    {
        return $user->id === $collection->user_id;
    }

    public function delete(User $user, MovieCollection $collection): bool
    {
        return $user->id === $collection->user_id;
    }
}
