<?php
namespace Database\Seeders;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

class DeliverySeeder extends Seeder
{
    public function run(): void
    {
        if (!DB::table('users')->where('email', 'admin@delivery.tn')->exists()) {
            $id = DB::table('users')->insertGetId(['name' => 'Admin', 'phone' => '00000000',
                'email' => 'admin@delivery.tn', 'password' => Hash::make(env('ADMIN_PASSWORD', 'change-me'))]);
            DB::table('user_roles')->insert(['user_id' => $id, 'role' => 'admin']);
        }
        if (DB::table('store_types')->count() === 0) {
            foreach (['Restaurants', 'Supermarchés', 'Pâtisseries', 'Fleuristes', 'Parapharmacies', 'Animaleries'] as $i => $n)
                DB::table('store_types')->insert(['name' => $n, 'sort_order' => $i]);
            $sid = DB::table('stores')->insertGetId(['store_type_id' => 1, 'name' => 'Chikos Express (démo)',
                'latitude' => 35.5047, 'longitude' => 11.0622, 'prep_time_min' => 15]);
            $pid = DB::table('products')->insertGetId(['store_id' => $sid, 'name' => 'Duo Chic', 'price' => 24.900, 'discount_percent' => 10]);
            $gid = DB::table('option_groups')->insertGetId(['product_id' => $pid, 'name' => 'Choisissez votre makloub', 'min_select' => 1, 'max_select' => 1]);
            DB::table('options')->insert([['group_id' => $gid, 'name' => 'Chawarma'], ['group_id' => $gid, 'name' => 'Escalope']]);
            DB::table('coupons')->insert(['code' => 'BIENVENUE10', 'type' => 'percent', 'value' => 10,
                'min_order' => 10, 'max_discount' => 8, 'first_order_only' => 1]);
        }
    }
}