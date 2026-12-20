<?php
namespace App\Services;

use App\Models\{Address, Coupon, Product, Setting, Store};
use Illuminate\Support\Facades\DB;

class PricingService
{
    public static function setting(string $key, $default = null)
    {
        return Setting::find($key)?->value ?? $default;
    }

    public static function km($lat1, $lng1, $lat2, $lng2): float
    {
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin($dLng / 2) ** 2;
        return 6371 * 2 * atan2(sqrt($a), sqrt(1 - $a));
    }

    public static function walletBalance(int $uid): float
    {
        return max(0, (float) DB::table('wallet_transactions')->where('user_id', $uid)
            ->where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))->sum('amount'));
    }

    public static function points(int $uid): int
    {
        return max(0, (int) DB::table('loyalty_transactions')->where('user_id', $uid)->sum('points'));
    }

    /** Calcule le détail complet d'une commande SANS l'enregistrer. */
    public function quote($user, array $data): array
    {
        $addr = Address::where('user_id', $user->id)->findOrFail($data['address_id']);
        $base = (float) self::setting('delivery_fee_base', 3);
        $far = (float) self::setting('delivery_fee_far', 5);
        $farKm = (float) self::setting('delivery_far_km', 3);

        $subtotal = $storeDiscount = $deliveryFee = 0;
        $pickups = [];
        foreach ($data['stores'] as $s) {
            $store = Store::where('is_active', 1)->where('is_partner', 1)->findOrFail($s['store_id']);
            $dist = round(self::km($addr->latitude, $addr->longitude, $store->latitude, $store->longitude), 2);
            $fee = $dist > $farKm ? $far : $base;          // frais PAR RETRAIT
            $items = [];
            foreach ($s['items'] as $it) {
                $p = Product::where('store_id', $store->id)->where('is_available', 1)->findOrFail($it['product_id']);
                $opts = DB::table('options')
                    ->join('option_groups', 'option_groups.id', '=', 'options.group_id')
                    ->where('option_groups.product_id', $p->id)
                    ->whereIn('options.id', $it['option_ids'] ?? [])
                    ->get(['options.name', 'options.extra_price']);
                $unit = (float) $p->price + (float) $opts->sum('extra_price');
                $qty = max(1, (int) $it['quantity']);
                $subtotal += $unit * $qty;
                $storeDiscount += $unit * $qty * $p->discount_percent / 100;
                $items[] = ['product_id' => $p->id, 'product_name' => $p->name, 'unit_price' => $unit,
                    'quantity' => $qty, 'options_text' => $opts->pluck('name')->implode(', ')];
            }
            $deliveryFee += $fee;
            $pickups[] = ['store_id' => $store->id, 'store_name' => $store->name,
                'distance_km' => $dist, 'delivery_fee' => $fee, 'items' => $items];
        }

        $afterStore = $subtotal - $storeDiscount;
        $couponDiscount = 0;
        $couponCode = null;
        if (!empty($data['coupon_code'])) {
            $c = Coupon::where('code', strtoupper(trim($data['coupon_code'])))->where('is_active', 1)->first();
            $no = fn ($m) => abort(422, $m);
            if (!$c) $no('Code promo invalide');
            if ($c->starts_at && now()->lt($c->starts_at)) $no("Ce code n'est pas encore actif");
            if ($c->ends_at && now()->gt($c->ends_at)) $no('Code promo expiré');
            if ($afterStore < $c->min_order) $no('Commande minimum : ' . number_format($c->min_order, 3) . ' TND');
            $uses = DB::table('coupon_usages')->where('coupon_id', $c->id);
            if ($c->max_uses && (clone $uses)->count() >= $c->max_uses) $no('Code promo épuisé');
            if ((clone $uses)->where('user_id', $user->id)->count() >= $c->max_uses_per_user) $no('Code déjà utilisé');
            if ($c->first_order_only && DB::table('orders')->where('user_id', $user->id)->where('status', '<>', 'cancelled')->exists())
                $no('Réservé à la première commande');
            if ($c->store_id && !in_array($c->store_id, array_column($pickups, 'store_id'))) $no('Code valable pour un autre commerce');
            $couponDiscount = match ($c->type) {
                'percent' => min($afterStore * $c->value / 100, $c->max_discount !== null ? (float) $c->max_discount : PHP_FLOAT_MAX),
                'fixed' => min((float) $c->value, $afterStore),
                'free_delivery' => $deliveryFee,
            };
            $couponCode = $c->code;
        }

        $total = max(0, $afterStore - $couponDiscount + $deliveryFee);

        $pointsUsed = 0;
        $pointsDiscount = 0;
        if (!empty($data['use_points'])) {
            $per = max(1, (int) self::setting('points_per_tnd_value', 100));
            $pointsUsed = min(self::points($user->id), (int) floor($total * $per));
            $pointsDiscount = round($pointsUsed / $per, 3);
            $total -= $pointsDiscount;
        }
        $walletUsed = 0;
        if (!empty($data['use_wallet'])) {
            $walletUsed = min(self::walletBalance($user->id), $total);
            $total -= $walletUsed;
        }

        return [
            'address_id' => $addr->id, 'pickups' => $pickups,
            'subtotal' => round($subtotal, 3), 'store_discount' => round($storeDiscount, 3),
            'coupon_code' => $couponCode, 'coupon_discount' => round($couponDiscount, 3),
            'points_used' => $pointsUsed, 'points_discount' => $pointsDiscount,
            'wallet_used' => round($walletUsed, 3), 'delivery_fee' => round($deliveryFee, 3),
            'total' => round($total, 3),
        ];
    }

    /** Cashback + points, appelé UNE fois quand la commande passe à "delivered". */
    public static function rewardOrder(object $o): void
    {
        if (DB::table('wallet_transactions')->where('order_id', $o->id)->where('type', 'cashback')->exists()) return;
        $min = (float) self::setting('cashback_min_order', 0);
        $amount = (float) self::setting('cashback_amount', 0);
        if ($amount > 0 && ($o->subtotal - $o->store_discount) >= $min) {
            DB::table('wallet_transactions')->insert([
                'user_id' => $o->user_id, 'amount' => $amount, 'type' => 'cashback', 'order_id' => $o->id,
                'expires_at' => now()->addDays((int) self::setting('cashback_expiry_days', 30)),
            ]);
        }
        $pts = (int) floor($o->total * (float) self::setting('points_per_tnd', 1));
        if ($pts > 0) {
            DB::table('loyalty_transactions')->insert(['user_id' => $o->user_id, 'points' => $pts, 'type' => 'earned', 'order_id' => $o->id]);
        }
    }
}