<?php
namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    private function roles($u) { return DB::table('user_roles')->where('user_id', $u->id)->pluck('role'); }

    public function register(Request $r)
    {
        $d = $r->validate([
            'name' => 'required|string|max:120', 'phone' => 'required|string|max:20|unique:users,phone',
            'email' => 'nullable|email|unique:users,email', 'password' => 'required|string|min:6',
        ]);
        $u = User::create($d);
        DB::table('user_roles')->insert(['user_id' => $u->id, 'role' => 'client']);
        return response()->json(['token' => $u->createToken('mobile')->plainTextToken, 'user' => $u, 'roles' => ['client']], 201);
    }

    public function login(Request $r)
    {
        $r->validate(['phone' => 'required', 'password' => 'required']);
        $u = User::where('phone', $r->phone)->first();
        if (!$u || !Hash::check($r->password, $u->password)) abort(422, 'Téléphone ou mot de passe incorrect');
        abort_if($u->status === 'blocked', 403, 'Compte bloqué');
        return ['token' => $u->createToken('mobile')->plainTextToken, 'user' => $u, 'roles' => $this->roles($u)];
    }

    public function me(Request $r) { return ['user' => $r->user(), 'roles' => $this->roles($r->user())]; }

    public function logout(Request $r) { $r->user()->currentAccessToken()->delete(); return ['ok' => true]; }
}