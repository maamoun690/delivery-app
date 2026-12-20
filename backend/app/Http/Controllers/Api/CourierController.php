<?php
namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CourierController extends Controller
{
    private function approved(Request $r)
    {
        $p = DB::table('courier_profiles')->where('user_id', $r->user()->id)->where('validation_status', 'approved')->first();
        abort_if(!$p, 403, "Profil livreur non validé");
        return $p;
    }

    public function online(Request $r)
    {
        $this->approved($r);
        DB::table('courier_profiles')->where('user_id', $r->user()->id)->update(['is_online' => (int) $r->boolean('online')]);
        return ['online' => $r->boolean('online')];
    }

    public function available(Request $r)
    {
        $this->approved($r);
        return DB::table('orders')->whereNull('courier_id')->whereIn('status', ['accepted', 'preparing', 'ready'])->orderBy('id')->get();
    }

    public function accept(Request $r, int $id)
    {
        $this->approved($r);
        $n = DB::table('orders')->where('id', $id)->whereNull('courier_id')
            ->whereIn('status', ['accepted', 'preparing', 'ready'])->update(['courier_id' => $r->user()->id]);
        abort_if($n === 0, 409, 'Commande déjà prise');
        return ['ok' => true];
    }

    public function location(Request $r)
    {
        $this->approved($r);
        $d = $r->validate(['order_id' => 'nullable|integer', 'latitude' => 'required|numeric', 'longitude' => 'required|numeric']);
        DB::table('courier_profiles')->where('user_id', $r->user()->id)->update(['current_lat' => $d['latitude'], 'current_lng' => $d['longitude']]);
        if (!empty($d['order_id'])) {
            abort_unless(DB::table('orders')->where('id', $d['order_id'])->where('courier_id', $r->user()->id)->exists(), 403);
            DB::table('courier_locations')->insert(['order_id' => $d['order_id'], 'courier_id' => $r->user()->id,
                'latitude' => $d['latitude'], 'longitude' => $d['longitude']]);
        }
        return ['ok' => true];
    }
}