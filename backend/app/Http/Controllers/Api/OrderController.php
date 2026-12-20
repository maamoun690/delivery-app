<?php
namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\PricingService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderController extends Controller
{
    private function valid(Request $r): array
    {
        return $r->validate([
            'address_id' => 'required|integer', 'stores' => 'required|array|min:1',
            'stores.*.store_id' => 'required|integer', 'stores.*.items' => 'required|array|min:1',
            'stores.*.items.*.product_id' => 'required|integer', 'stores.*.items.*.quantity' => 'required|integer|min:1',
            'stores.*.items.*.option_ids' => 'array', 'coupon_code' => 'nullable|string',
            'use_points' => 'boolean', 'use_wallet' => 'boolean', 'note' => 'nullable|string|max:255',
            'payment_method' => 'in:cash,wallet,card',
        ]);
    }

    private function details(int $id): array
    {
        $o = DB::table('orders')->find($id);
        abort_if(!$o, 404);
        $pickups = DB::table('order_pickups')->join('stores', 'stores.id', '=', 'order_pickups.store_id')
            ->where('order_id', $id)->get(['order_pickups.*', 'stores.name as store_name']);
        $items = DB::table('order_items')->whereIn('pickup_id', $pickups->pluck('id'))->get()->groupBy('pickup_id');
        $pickups = $pickups->map(fn ($p) => (object) array_merge((array) $p, ['items' => $items[$p->id] ?? []]));
        return ['order' => $o, 'pickups' => $pickups,
            'history' => DB::table('order_status_history')->where('order_id', $id)->orderBy('id')->get()];
    }

    public function quote(Request $r, PricingService $p) { return $p->quote($r->user(), $this->valid($r)); }

    public function index(Request $r)
    {
        return DB::table('orders')->where('user_id', $r->user()->id)->orderByDesc('id')->limit(50)->get();
    }

    public function show(Request $r, int $id)
    {
        $d = $this->details($id);
        abort_unless($d['order']->user_id == $r->user()->id, 403);
        return $d;
    }

    public function store(Request $r, PricingService $p)
    {
        $data = $this->valid($r);
        $q = $p->quote($r->user(), $data);
        $uid = $r->user()->id;
        $id = DB::transaction(function () use ($q, $data, $uid) {
            $id = DB::table('orders')->insertGetId([
                'user_id' => $uid, 'address_id' => $q['address_id'], 'status' => 'pending',
                'payment_method' => $data['payment_method'] ?? 'cash', 'note' => $data['note'] ?? null,
                'subtotal' => $q['subtotal'], 'store_discount' => $q['store_discount'],
                'coupon_code' => $q['coupon_code'], 'coupon_discount' => $q['coupon_discount'],
                'points_used' => $q['points_used'], 'points_discount' => $q['points_discount'],
                'wallet_used' => $q['wallet_used'], 'delivery_fee' => $q['delivery_fee'], 'total' => $q['total'],
            ]);
            foreach ($q['pickups'] as $pk) {
                $pid = DB::table('order_pickups')->insertGetId(['order_id' => $id, 'store_id' => $pk['store_id'],
                    'distance_km' => $pk['distance_km'], 'delivery_fee' => $pk['delivery_fee']]);
                foreach ($pk['items'] as $it) DB::table('order_items')->insert($it + ['pickup_id' => $pid]);
            }
            DB::table('order_status_history')->insert(['order_id' => $id, 'status' => 'pending', 'changed_by' => $uid]);
            if ($q['coupon_code']) {
                DB::table('coupon_usages')->insert(['coupon_id' => DB::table('coupons')->where('code', $q['coupon_code'])->value('id'),
                    'user_id' => $uid, 'order_id' => $id]);
            }
            if ($q['wallet_used'] > 0) DB::table('wallet_transactions')->insert(['user_id' => $uid, 'amount' => -$q['wallet_used'], 'type' => 'used', 'order_id' => $id]);
            if ($q['points_used'] > 0) DB::table('loyalty_transactions')->insert(['user_id' => $uid, 'points' => -$q['points_used'], 'type' => 'used', 'order_id' => $id]);
            return $id;
        });
        return response()->json($this->details($id), 201);
    }

    public function updateStatus(Request $r, int $id)
    {
        $r->validate(['status' => 'required|in:accepted,preparing,ready,picked_up,on_the_way,delivered,cancelled']);
        $o = DB::table('orders')->find($id);
        abort_if(!$o, 404);
        $u = $r->user();
        $s = $r->status;
        $roles = DB::table('user_roles')->where('user_id', $u->id)->pluck('role')->all();
        $isStoreOwner = in_array('partner', $roles) && DB::table('order_pickups')
            ->join('stores', 'stores.id', '=', 'order_pickups.store_id')
            ->where('order_pickups.order_id', $id)->where('stores.owner_user_id', $u->id)->exists();
        $ok = in_array('admin', $roles)
            || ($isStoreOwner && in_array($s, ['accepted', 'preparing', 'ready', 'cancelled']))
            || (in_array('courier', $roles) && $o->courier_id == $u->id && in_array($s, ['picked_up', 'on_the_way', 'delivered']))
            || ($o->user_id == $u->id && $s === 'cancelled' && $o->status === 'pending');
        abort_unless($ok, 403, 'Action non autorisée');

        DB::table('orders')->where('id', $id)->update(['status' => $s] + ($s === 'delivered' ? ['delivered_at' => now()] : []));
        DB::table('order_status_history')->insert(['order_id' => $id, 'status' => $s, 'changed_by' => $u->id]);
        if ($s === 'delivered') PricingService::rewardOrder(DB::table('orders')->find($id));
        return $this->details($id);
    }

    public function tracking(Request $r, int $id)
    {
        $o = DB::table('orders')->where('id', $id)->where('user_id', $r->user()->id)->first();
        abort_if(!$o, 404);
        return ['status' => $o->status, 'courier_location' => DB::table('courier_locations')->where('order_id', $id)
            ->orderByDesc('id')->first(['latitude', 'longitude', 'recorded_at'])];
    }
}