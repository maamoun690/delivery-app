<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class PartnerApplication extends Model
{
    protected $table = 'partner_applications';
    public $timestamps = false;
    protected $guarded = [];
    protected static function booted(): void
    {
        static::updated(function ($a) {
            if ($a->status === 'approved') {
                DB::table('user_roles')->insertOrIgnore(['user_id' => $a->user_id, 'role' => 'partner']);
            }
        });
    }
}