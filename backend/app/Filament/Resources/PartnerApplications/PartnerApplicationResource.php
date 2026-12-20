<?php

namespace App\Filament\Resources\PartnerApplications;

use App\Filament\Resources\PartnerApplications\Pages\CreatePartnerApplication;
use App\Filament\Resources\PartnerApplications\Pages\EditPartnerApplication;
use App\Filament\Resources\PartnerApplications\Pages\ListPartnerApplications;
use App\Filament\Resources\PartnerApplications\Schemas\PartnerApplicationForm;
use App\Filament\Resources\PartnerApplications\Tables\PartnerApplicationsTable;
use App\Models\PartnerApplication;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Table;

class PartnerApplicationResource extends Resource
{
    protected static ?string $model = PartnerApplication::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedRectangleStack;

    public static function form(Schema $schema): Schema
    {
        return PartnerApplicationForm::configure($schema);
    }

    public static function table(Table $table): Table
    {
        return PartnerApplicationsTable::configure($table);
    }

    public static function getRelations(): array
    {
        return [
            //
        ];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListPartnerApplications::route('/'),
            'create' => CreatePartnerApplication::route('/create'),
            'edit' => EditPartnerApplication::route('/{record}/edit'),
        ];
    }
}
