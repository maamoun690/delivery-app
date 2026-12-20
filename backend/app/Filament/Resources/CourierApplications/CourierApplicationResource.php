<?php

namespace App\Filament\Resources\CourierApplications;

use App\Filament\Resources\CourierApplications\Pages\CreateCourierApplication;
use App\Filament\Resources\CourierApplications\Pages\EditCourierApplication;
use App\Filament\Resources\CourierApplications\Pages\ListCourierApplications;
use App\Filament\Resources\CourierApplications\Schemas\CourierApplicationForm;
use App\Filament\Resources\CourierApplications\Tables\CourierApplicationsTable;
use App\Models\CourierApplication;
use BackedEnum;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Table;

class CourierApplicationResource extends Resource
{
    protected static ?string $model = CourierApplication::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedRectangleStack;

    public static function form(Schema $schema): Schema
    {
        return CourierApplicationForm::configure($schema);
    }

    public static function table(Table $table): Table
    {
        return CourierApplicationsTable::configure($table);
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
            'index' => ListCourierApplications::route('/'),
            'create' => CreateCourierApplication::route('/create'),
            'edit' => EditCourierApplication::route('/{record}/edit'),
        ];
    }
}
