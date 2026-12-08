<?php

namespace App\Filament\Resources;

use App\Models\ReviewReply;

class ReviewReplyResource extends BaseResource
{
    protected static ?string $model = ReviewReply::class;

    public static function getPages(): array
    {
        return ['index' => ReviewReplyResource\Pages\ManageReviewReply::route('/')];
    }
}
