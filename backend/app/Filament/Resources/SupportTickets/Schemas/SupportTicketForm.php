<?php

namespace App\Filament\Resources\SupportTickets\Schemas;

use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Schema;

class SupportTicketForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('user_id')
                    ->required()
                    ->numeric(),
                TextInput::make('order_id')
                    ->numeric()
                    ->default(null),
                TextInput::make('subject')
                    ->required(),
                Select::make('status')
                    ->options(['open' => 'Open', 'in_progress' => 'In progress', 'closed' => 'Closed'])
                    ->default('open'),
            ]);
    }
}
