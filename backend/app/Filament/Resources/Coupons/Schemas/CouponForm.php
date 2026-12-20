<?php

namespace App\Filament\Resources\Coupons\Schemas;

use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Schemas\Schema;

class CouponForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('code')
                    ->required(),
                Select::make('type')
                    ->options(['percent' => 'Percent', 'fixed' => 'Fixed', 'free_delivery' => 'Free delivery'])
                    ->required(),
                TextInput::make('value')
                    ->numeric()
                    ->default(0.0),
                TextInput::make('min_order')
                    ->numeric()
                    ->default(0.0),
                TextInput::make('max_discount')
                    ->numeric()
                    ->default(null),
                DateTimePicker::make('starts_at'),
                DateTimePicker::make('ends_at'),
                TextInput::make('max_uses')
                    ->numeric()
                    ->default(null),
                TextInput::make('max_uses_per_user')
                    ->numeric()
                    ->default(1),
                TextInput::make('store_id')
                    ->numeric()
                    ->default(null),
                Toggle::make('first_order_only'),
                Toggle::make('is_active'),
            ]);
    }
}
