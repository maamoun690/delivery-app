<?php

namespace App\Filament\Resources\Orders\Schemas;

use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Schema;

class OrderForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('user_id')
                    ->required()
                    ->numeric(),
                TextInput::make('address_id')
                    ->required()
                    ->numeric(),
                TextInput::make('courier_id')
                    ->numeric()
                    ->default(null),
                Select::make('status')
                    ->options([
            'pending' => 'Pending',
            'accepted' => 'Accepted',
            'preparing' => 'Preparing',
            'ready' => 'Ready',
            'picked_up' => 'Picked up',
            'on_the_way' => 'On the way',
            'delivered' => 'Delivered',
            'cancelled' => 'Cancelled',
        ])
                    ->default('pending'),
                Select::make('payment_method')
                    ->options(['cash' => 'Cash', 'wallet' => 'Wallet', 'card' => 'Card'])
                    ->default('cash'),
                TextInput::make('note')
                    ->default(null),
                TextInput::make('subtotal')
                    ->required()
                    ->numeric(),
                TextInput::make('store_discount')
                    ->numeric()
                    ->default(0.0),
                TextInput::make('coupon_code')
                    ->default(null),
                TextInput::make('coupon_discount')
                    ->numeric()
                    ->default(0.0),
                TextInput::make('points_used')
                    ->numeric()
                    ->default(0),
                TextInput::make('points_discount')
                    ->numeric()
                    ->default(0.0),
                TextInput::make('wallet_used')
                    ->numeric()
                    ->default(0.0),
                TextInput::make('delivery_fee')
                    ->required()
                    ->numeric(),
                TextInput::make('total')
                    ->required()
                    ->numeric(),
                TextInput::make('cancel_reason')
                    ->default(null),
                DateTimePicker::make('delivered_at'),
            ]);
    }
}
