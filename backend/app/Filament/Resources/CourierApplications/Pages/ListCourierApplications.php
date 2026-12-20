<?php

namespace App\Filament\Resources\CourierApplications\Pages;

use App\Filament\Resources\CourierApplications\CourierApplicationResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ListRecords;

class ListCourierApplications extends ListRecords
{
    protected static string $resource = CourierApplicationResource::class;

    protected function getHeaderActions(): array
    {
        return [
            CreateAction::make(),
        ];
    }
}
