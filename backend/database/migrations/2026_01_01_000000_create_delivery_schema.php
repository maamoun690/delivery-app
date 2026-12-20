<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration {
    public function up(): void
    {
        $sql = file_get_contents(database_path('schema.sql'));
        $sql = preg_replace('/^\s*(CREATE DATABASE|USE)\b.*$/mi', '', $sql);
        DB::unprepared($sql);
        DB::statement('ALTER TABLE users ADD remember_token VARCHAR(100) NULL');
    }
    public function down(): void {}
};