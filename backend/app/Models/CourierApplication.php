<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class CourierApplication extends Model
{
    protected $table = 'courier_applications';
    public $timestamps = false;
    protected $guarded = [];
    protected static function booted(): void
    {
        static::updated(function ($a) {
            if ($a->status !== 'approved') return;
            DB::table('user_roles')->insertOrIgnore(['user_id' => $a->user_id, 'role' => 'courier']);
            DB::table('courier_profiles')->updateOrInsert(
                ['user_id' => $a->user_id],
                ['vehicle' => $a->vehicle, 'validation_status' => 'approved']
            );
        });
    }
}