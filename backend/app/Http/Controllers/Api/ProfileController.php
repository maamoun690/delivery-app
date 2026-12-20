<?php
namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\PricingService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ProfileController extends Controller
{
    public function addresses(Request $r) { return DB::table('addresses')->where('user_id', $r->user()->id)->get(); }

    public function addAddress(Request $r)
    {
        $d = $r->validate(['label' => 'nullable|string|max:60', 'address_text' => 'required|string|max:255',
            'latitude' => 'required|numeric', 'longitude' => 'required|numeric', 'is_default' => 'boolean']);
        $d['user_id'] = $r->user()->id;
        return response()->json(DB::table('addresses')->find(DB::table('addresses')->insertGetId($d)), 201);
    }

    public function wallet(Request $r)
    {
        $id = $r->user()->id;
        return ['wallet' => PricingService::walletBalance($id), 'points' => PricingService::points($id),
            'transactions' => DB::table('wallet_transactions')->where('user_id', $id)->orderByDesc('id')->limit(30)->get()];
    }

    public function notifications(Request $r)
    {
        return DB::table('notifications')->where(fn ($q) => $q->whereNull('user_id')->orWhere('user_id', $r->user()->id))
            ->orderByDesc('id')->limit(50)->get();
    }

    public function applyCourier(Request $r)
    {
        $d = $r->validate(['vehicle' => 'required|in:moto,velo,voiture', 'documents_json' => 'nullable|array']);
        DB::table('courier_applications')->insert(['user_id' => $r->user()->id, 'vehicle' => $d['vehicle'],
            'documents_json' => json_encode($d['documents_json'] ?? [])]);
        return response()->json(['ok' => true, 'status' => 'pending'], 201);
    }

    public function applyPartner(Request $r)
    {
        $d = $r->validate(['business_name' => 'required|string|max:140', 'store_type_id' => 'nullable|integer',
            'phone' => 'nullable|string|max:20', 'address_text' => 'nullable|string|max:255']);
        DB::table('partner_applications')->insert($d + ['user_id' => $r->user()->id]);
        return response()->json(['ok' => true, 'status' => 'pending'], 201);
    }
}