<?php
namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class FixUtf8Data extends Command
{
    protected $signature = 'db:fix-utf8';
    protected $description = 'Convertit la base en utf8mb4 et répare les accents mal encodés';

    private array $cols = [
        'store_types' => ['name'], 'stores' => ['name', 'address_text'], 'products' => ['name', 'description'],
        'product_categories' => ['name'], 'option_groups' => ['name'], 'options' => ['name'],
        'banners' => ['title'], 'settings' => ['value'], 'notifications' => ['title', 'body'],
    ];

    public function handle(): int
    {
        $db = DB::selectOne('select database() as d')->d;
        DB::statement("ALTER DATABASE `$db` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
        $tables = DB::select("select table_name as t from information_schema.tables where table_schema = ? and table_collation not like 'utf8mb4%'", [$db]);
        foreach ($tables as $r) {
            DB::statement("ALTER TABLE `{$r->t}` CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci");
            $this->line("Table convertie : {$r->t}");
        }

        $n = 0;
        foreach ($this->cols as $table => $cols) {
            $pk = $table === 'settings' ? 'key' : 'id';
            foreach (DB::table($table)->get() as $row) {
                $upd = [];
                foreach ($cols as $c) {
                    $v = $row->$c ?? null;
                    if (!is_string($v) || !preg_match('/Ã|â€/u', $v)) continue;
                    $f = mb_convert_encoding($v, 'Windows-1252', 'UTF-8');
                    if ($f !== $v && mb_check_encoding($f, 'UTF-8')) $upd[$c] = $f;
                }
                if ($upd) { DB::table($table)->where($pk, $row->$pk)->update($upd); $n++; }
            }
        }
        $this->info("Base en utf8mb4. $n ligne(s) de texte réparée(s).");
        return 0;
    }
}