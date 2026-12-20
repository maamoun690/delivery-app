<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        if (!Schema::hasColumn('stores', 'is_partner')) {
            Schema::table('stores', function (Blueprint $t) {
                $t->boolean('is_partner')->default(true)->after('is_active');
            });
        }
    }
    public function down(): void {}
};