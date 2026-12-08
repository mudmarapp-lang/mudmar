<?php

namespace App\Filament\Resources;

use App\Models\Category;

class CategoryResource extends BaseResource
{
    protected static ?string $model = Category::class;

    public static function getPages(): array
    {
        return ['index' => CategoryResource\Pages\ManageCategory::route('/')];
    }
}
