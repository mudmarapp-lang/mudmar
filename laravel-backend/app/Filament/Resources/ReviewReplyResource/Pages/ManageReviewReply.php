<?php

namespace App\Filament\Resources\ReviewReplyResource\Pages;

use App\Filament\Resources\ReviewReplyResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManageReviewReply extends ManageRecords
{
    protected static string $resource = ReviewReplyResource::class;

    protected function getHeaderActions(): array
    {
        return static::getResource()::canCreate() ? [CreateAction::make()] : [];
    }
}
