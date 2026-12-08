<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Rules\Password;

class ProfileController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'user' => $user,
            'favorites_count' => $user->favorites()->whereHas('place', fn ($query) => $query->where('status', 'published')->whereHas('organization', fn ($organization) => $organization->where('is_active', true)))->count(),
            'bookings_count' => $user->bookings()->count(),
        ]);
    }

    public function update(Request $request): JsonResponse
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => 'required|string|max:255',
            'phone' => ['nullable', 'string', 'regex:/^\+9665[0-9]{8}$/', Rule::unique('users', 'phone')->ignore($user->id)],
        ]);
        $user->update($data);

        return response()->json($user);
    }

    public function preferences(Request $request): JsonResponse
    {
        $data = $request->validate([
            'email_notifications' => 'required|boolean',
            'app_notifications' => 'required|boolean',
        ]);
        $request->user()->forceFill($data)->save();

        return response()->json($request->user());
    }

    public function password(Request $request): Response
    {
        $data = $request->validate([
            'current_password' => 'required|string|current_password:sanctum',
            'password' => ['required', 'confirmed', Password::min(12)->mixedCase()->numbers()],
        ]);
        DB::transaction(function () use ($request, $data): void {
            $request->user()->update(['password' => $data['password']]);
            $request->user()->tokens()->delete();
        });

        return response()->noContent();
    }
}
