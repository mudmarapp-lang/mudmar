<?php

namespace App\Http\Controllers\Api\Owner;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function login(Request $request): JsonResponse
    {
        $data = $request->validate(['email' => 'required|email', 'password' => 'required|string|max:255']);
        $user = User::where('email', $data['email'])->first();
        if (! $user || ! Hash::check($data['password'], $user->password ?? '') || ! $user->is_active || (! $user->is_admin && ! $user->organizations()->where('organizations.is_active', true)->wherePivot('is_active', true)->exists())) {
            throw ValidationException::withMessages(['email' => 'Invalid owner-app credentials.']);
        }

        return response()->json(['user' => $user, 'token' => $user->createToken('owner-app', ['owner'])->plainTextToken]);
    }
}
