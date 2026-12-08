<?php

namespace App\Models;

use Carbon\CarbonImmutable;
use DateTimeInterface;
use Illuminate\Database\Eloquent\Model;

abstract class DomainModel extends Model
{
    protected $guarded = ['id'];

    protected function serializeDate(DateTimeInterface $date): string
    {
        return CarbonImmutable::instance($date)->setTimezone('Asia/Riyadh')->toIso8601String();
    }
}
