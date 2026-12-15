<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

class Place extends DomainModel
{
    protected $attributes = ['timezone' => 'Asia/Riyadh', 'city' => 'الرياض', 'booking_type' => 'packages', 'section' => 'both', 'status' => 'draft', 'cancellation_notice_hours' => 12];

    use SoftDeletes;

    protected $table = 'places';

    protected $hidden = ['rating_sum'];

    protected $appends = ['aggregate_rating', 'review_count'];

    protected function casts(): array
    {
        return [
            'visit_count' => 'integer', 'content_version' => 'integer',
            'is_recommended' => 'boolean',
            'avg_rating' => 'float',
            'total_reviews' => 'integer',
            'rating_sum' => 'integer',
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'cancellation_notice_hours' => 'integer',
        ];
    }

    public function getAggregateRatingAttribute(): ?float
    {
        return $this->avg_rating;
    }

    public function getReviewCountAttribute(): int
    {
        return (int) $this->total_reviews;
    }

    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function coverImage(): HasOne
    {
        return $this->hasOne(PlaceImage::class)->where('is_cover', true)->oldestOfMany();
    }

    public function images(): HasMany
    {
        return $this->hasMany(PlaceImage::class);
    }

    public function openingHours(): HasMany
    {
        return $this->hasMany(PlaceOpeningHour::class);
    }

    public function packages(): HasMany
    {
        return $this->hasMany(Package::class);
    }

    public function resources(): HasMany
    {
        return $this->hasMany(Resource::class);
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }

    public function favorites(): HasMany
    {
        return $this->hasMany(Favorite::class);
    }

    public function amenities(): BelongsToMany
    {
        return $this->belongsToMany(Amenity::class, 'place_amenities');
    }
}
