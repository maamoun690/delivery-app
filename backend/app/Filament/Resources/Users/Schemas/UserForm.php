<?php

namespace App\Filament\Resources\Users\Schemas;

use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Schema;

class UserForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                TextInput::make('name')
                    ->required(),
                TextInput::make('phone')
                    ->tel()
                    ->required(),
                TextInput::make('email')
                    ->label('Email address')
                    ->email()
                    ->default(null),
                TextInput::make('password')
                    ->password()
                    ->required(),
                TextInput::make('avatar_url')
                    ->url()
                    ->default(null),
                Select::make('status')
                    ->options(['active' => 'Active', 'blocked' => 'Blocked'])
                    ->default('active'),
            ]);
    }
}
