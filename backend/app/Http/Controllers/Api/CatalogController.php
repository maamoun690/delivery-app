<?php
namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CatalogController extends Controller
{
    public function config()
    {
        return DB::table('settings')->whereIn('key', ['app_name', 'logo_url', 'primary_color', 'support_phone', 'maintenance_mode'])
            ->pluck('value', 'key');
    }

    public function home()
    {
        return [
            'config' => $this->config(),
            'types' => DB::table('store_types')->where('is_active', 1)->orderBy('sort_order')->get(),
            'banners' => DB::table('banners')->where('is_active', 1)
                ->where(fn ($q) => $q->whereNull('starts_at')->orWhere('starts_at', '<=', now()))
                ->where(fn ($q) => $q->whereNull('ends_at')->orWhere('ends_at', '>=', now()))
                ->orderBy('sort_order')->get(),
        ];
    }

    public function stores(Request $r)
    {
        $q = DB::table('stores')->where('is_active', 1)->orderByDesc('is_partner');
        if ($r->type_id) $q->where('store_type_id', $r->type_id);
        if ($r->q) $q->where('name', 'like', '%' . $r->q . '%');
        if ($r->lat && $r->lng) {
            $q->selectRaw('stores.*, (6371*acos(least(1, cos(radians(?))*cos(radians(latitude))*cos(radians(longitude)-radians(?))+sin(radians(?))*sin(radians(latitude))))) as distance_km',
                [$r->lat, $r->lng, $r->lat])->orderBy('distance_km');
        }
        return $q->limit(min((int) ($r->limit ?: 300), 1000))->get();
    }

    public function menu(int $id)
    {
        $store = DB::table('stores')->find($id);
        abort_if(!$store, 404);
        $products = DB::table('products')->where('store_id', $id)->where('is_available', 1)->get();
        $groups = DB::table('option_groups')->whereIn('product_id', $products->pluck('id'))->get();
        $options = DB::table('options')->whereIn('group_id', $groups->pluck('id'))->get()->groupBy('group_id');
        $groups = $groups->map(fn ($g) => (object) array_merge((array) $g, ['options' => $options[$g->id] ?? []]))->groupBy('product_id');
        $products = $products->map(fn ($p) => (object) array_merge((array) $p, ['option_groups' => $groups[$p->id] ?? []]));
        return [
            'store' => $store,
            'categories' => DB::table('product_categories')->where('store_id', $id)->orderBy('sort_order')->get(),
            'products' => $products,
        ];
    }
}