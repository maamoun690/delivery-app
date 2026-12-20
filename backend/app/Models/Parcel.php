<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;

class Parcel extends Model
{
    protected $table = 'parcels';
    public $timestamps = false;
    protected $guarded = [];
}
