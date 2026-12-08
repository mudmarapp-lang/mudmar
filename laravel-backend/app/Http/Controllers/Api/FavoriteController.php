<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Favorite;
use App\Models\Place;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class FavoriteController extends Controller
{
    public function show(Request $request, Place $place): JsonResponse
    {
        abort_unless($place->status === 'published', 404);

        return response()->json(['favorited' => Favorite::where('user_id', $request->user()->id)->where('place_id', $place->id)->exists()]);
    }

    public function store(Request $request, Place $place): JsonResponse
    {
        abort_unless($place->status === 'published', 404);
        Favorite::firstOrCreate(['user_id' => $request->user()->id, 'place_id' => $place->id]);

        return response()->json(['favorited' => true]);
    }

    public function destroy(Request $request, Place $place): Response
    {
        Favorite::where('user_id', $request->user()->id)->where('place_id', $place->id)->delete();

        return response()->noContent();
    }
}
