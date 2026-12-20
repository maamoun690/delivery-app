<?php

namespace App\Filament\Resources\CourierApplications\Pages;

use App\Filament\Resources\CourierApplications\CourierApplicationResource;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditCourierApplication extends EditRecord
{
    protected static string $resource = CourierApplicationResource::class;

    protected function getHeaderActions(): array
    {
        return [
            DeleteAction::make(),
        ];
    }
}
