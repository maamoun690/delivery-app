<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class OrderPickup extends Model
{
    protected $table = 'order_pickups';
    public $timestamps = false;
    protected $guarded = [];
}
