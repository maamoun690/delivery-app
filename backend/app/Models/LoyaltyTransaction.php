<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class LoyaltyTransaction extends Model
{
    protected $table = 'loyalty_transactions';
    public $timestamps = false;
    protected $guarded = [];
}
