<?php

namespace App\Filament\Resources\Stores\Schemas;

use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\TimePicker;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Schema;

class StoreForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('store_type_id')
                    ->required()
                    ->numeric(),
                TextInput::make('owner_user_id')
                    ->numeric()
                    ->default(null),
                TextInput::make('name')
                    ->required(),
                TextInput::make('logo_url')
                    ->url()
                    ->default(null),
                TextInput::make('cover_url')
                    ->url()
                    ->default(null),
                TextInput::make('phone')
                    ->tel()
                    ->default(null),
                TextInput::make('address_text')
                    ->default(null),
                TextInput::make('latitude')
                    ->required()
                    ->numeric(),
                TextInput::make('longitude')
                    ->required()
                    ->numeric(),
                TextInput::make('prep_time_min')
                    ->numeric()
                    ->default(15),
                TimePicker::make('opens_at'),
                TimePicker::make('closes_at'),
                Toggle::make('is_open'),
                Toggle::make('is_active'),
                Toggle::make('is_partner')
                    ->required(),
                TextInput::make('rating_avg')
                    ->numeric()
                    ->default(null),
                TextInput::make('rating_count')
                    ->numeric()
                    ->default(0),
            ]);
    }
}
