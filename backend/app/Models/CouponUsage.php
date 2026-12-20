<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class CouponUsage extends Model
{
    protected $table = 'coupon_usages';
    public $timestamps = false;
    protected $guarded = [];
}
