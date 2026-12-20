<?php
namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

class ImportOsmStores extends Command
{
    protected $signature = 'stores:import-osm {--lat=35.5047} {--lng=11.0622} {--radius=4000}';
    protected $description = 'Importe les commerces proches depuis OpenStreetMap (annuaire, non partenaires)';

    public function handle(): int
    {
        $lat = (float) $this->option('lat');
        $lng = (float) $this->option('lng');
        $r = (int) $this->option('radius');
        $around = "(around:$r,$lat,$lng)";
        $query = '[out:json][timeout:120];('
            . 'nwr["amenity"~"^(restaurant|fast_food|cafe|pharmacy)$"]' . $around . ';'
            . 'nwr["shop"~"^(supermarket|convenience|pastry|bakery|florist|chemist|pet)$"]' . $around . ';'
            . ');out center tags;';

        $res = Http::withHeaders(['User-Agent' => 'delivery-app-import/1.0'])
            ->timeout(150)->asForm()->post('https://overpass-api.de/api/interpreter', ['data' => $query]);
        if (!$res->ok()) {
            $this->error('Overpass : HTTP ' . $res->status() . ' (réessaie dans une minute)');
            return 1;
        }

        // Ordre : Restaurants, Supermarchés, Pâtisseries, Fleuristes, Parapharmacies, Animaleries
        $types = DB::table('store_types')->orderBy('sort_order')->pluck('id')->values();
        if ($types->count() < 6) {
            $this->error('Les 6 catégories de départ sont introuvables.');
            return 1;
        }
        $map = ['restaurant' => 0, 'fast_food' => 0, 'cafe' => 0, 'supermarket' => 1, 'convenience' => 1,
            'pastry' => 2, 'bakery' => 2, 'florist' => 3, 'pharmacy' => 4, 'chemist' => 4, 'pet' => 5];

        $added = 0;
        $skipped = 0;
        foreach ($res->json('elements', []) as $e) {
            $t = $e['tags'] ?? [];
            $name = trim($t['name:fr'] ?? $t['name'] ?? '');
            $kind = collect([$t['amenity'] ?? null, $t['shop'] ?? null])->first(fn ($k) => $k !== null && isset($map[$k]));
            $la = $e['lat'] ?? $e['center']['lat'] ?? null;
            $lo = $e['lon'] ?? $e['center']['lon'] ?? null;
            if ($name === '' || !$kind || $la === null || $lo === null) { $skipped++; continue; }

            $dup = DB::table('stores')->where('name', $name)
                ->whereBetween('latitude', [$la - 0.002, $la + 0.002])
                ->whereBetween('longitude', [$lo - 0.002, $lo + 0.002])->exists();
            if ($dup) { $skipped++; continue; }

            DB::table('stores')->insert([
                'store_type_id' => $types[$map[$kind]],
                'name' => mb_substr($name, 0, 140),
                'latitude' => $la, 'longitude' => $lo,
                'address_text' => mb_substr(trim(($t['addr:housenumber'] ?? '') . ' ' . ($t['addr:street'] ?? '')), 0, 255) ?: null,
                'phone' => mb_substr($t['phone'] ?? $t['contact:phone'] ?? '', 0, 20) ?: null,
                'is_active' => 1, 'is_partner' => 0, 'is_open' => 1, 'prep_time_min' => 15,
            ]);
            $added++;
        }
        $this->info("$added commerces ajoutés (annuaire), $skipped ignorés. Données © contributeurs OpenStreetMap.");
        return 0;
    }
}