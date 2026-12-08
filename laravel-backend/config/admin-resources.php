<?php

return [
    'Organization' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'slug' => [
                'type' => 'string',
                'required' => true,
                'unique' => true,
            ],
            'contact_email' => [
                'type' => 'string',
                'required' => false,
            ],
            'contact_phone' => [
                'type' => 'string',
                'required' => false,
            ],
            'is_active' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
        ],
        'columns' => ['name', 'is_active', 'slug', 'contact_email', 'contact_phone'],
    ],
    'OrganizationUser' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'organization_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'organization',
                'title' => 'name',
            ],
            'user_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'role' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'owner' => 'Owner',
                    'manager' => 'Manager',
                    'staff' => 'Staff',
                ],
                'default' => 'staff',
            ],
        ],
        'columns' => ['organization_id', 'user_id', 'role'],
    ],
    'Category' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'description' => [
                'type' => 'text',
                'required' => false,
            ],
            'description_en' => [
                'type' => 'text',
                'required' => false,
            ],
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'name_en' => [
                'type' => 'string',
                'required' => false,
            ],
            'slug' => [
                'type' => 'string',
                'required' => true,
                'unique' => true,
            ],
            'icon' => [
                'type' => 'string',
                'required' => false,
            ],
            'sort_order' => [
                'type' => 'unsignedInteger',
                'required' => true,
                'default' => 0,
            ],
            'is_active' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
        ],
        'columns' => ['name', 'description', 'is_active', 'slug', 'icon', 'sort_order'],
    ],
    'Place' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'organization_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'organization',
                'title' => 'name',
            ],
            'category_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'category',
                'title' => 'name',
            ],
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'slug' => [
                'type' => 'string',
                'required' => true,
                'unique' => true,
            ],
            'description' => [
                'type' => 'text',
                'required' => false,
            ],
            'address' => [
                'type' => 'string',
                'required' => true,
            ],
            'city' => [
                'type' => 'string',
                'required' => true,
                'default' => 'الرياض',
            ],
            'district' => [
                'type' => 'string',
                'required' => false,
            ],
            'latitude' => [
                'type' => 'decimal',
                'required' => false,
            ],
            'longitude' => [
                'type' => 'decimal',
                'required' => false,
            ],
            'timezone' => [
                'type' => 'enum',
                'required' => true,
                'default' => 'Asia/Riyadh',
                'options' => [
                    'Asia/Riyadh' => 'Asia/Riyadh',
                ],
            ],
            'phone' => [
                'type' => 'string',
                'required' => false,
            ],
            'whatsapp' => [
                'type' => 'string',
                'required' => false,
            ],
            'booking_type' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'packages' => 'Packages',
                    'slots' => 'Slots',
                    'both' => 'Both',
                ],
                'default' => 'packages',
            ],
            'status' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'draft' => 'Draft',
                    'published' => 'Published',
                    'archived' => 'Archived',
                ],
                'default' => 'draft',
            ],
            'cancellation_notice_hours' => [
                'type' => 'unsignedInteger',
                'required' => true,
                'default' => 12,
            ],
            'cancellation_policy' => [
                'type' => 'text',
                'required' => false,
            ],
        ],
        'columns' => ['name', 'organization_id', 'status', 'booking_type', 'category_id', 'slug'],
    ],
    'PlaceImage' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'path' => [
                'type' => 'string',
                'required' => true,
            ],
            'alt_text' => [
                'type' => 'string',
                'required' => false,
            ],
            'is_cover' => [
                'type' => 'boolean',
                'required' => true,
                'default' => false,
            ],
            'sort_order' => [
                'type' => 'unsignedInteger',
                'required' => true,
                'default' => 0,
            ],
        ],
        'columns' => ['place_id', 'path', 'alt_text', 'is_cover', 'sort_order'],
    ],
    'Amenity' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'name_en' => [
                'type' => 'string',
                'required' => false,
            ],
            'slug' => [
                'type' => 'string',
                'required' => true,
                'unique' => true,
            ],
            'icon' => [
                'type' => 'string',
                'required' => false,
            ],
        ],
        'columns' => ['name', 'slug', 'icon'],
    ],
    'PlaceAmenity' => [
        'editable' => false,
        'group' => 'Places',
        'fields' => [
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'amenity_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'amenity',
                'title' => 'name',
            ],
        ],
        'columns' => ['place_id', 'amenity_id'],
    ],
    'PlaceOpeningHour' => [
        'editable' => true,
        'group' => 'Places',
        'fields' => [
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'weekday' => [
                'type' => 'smallInteger',
                'required' => true,
            ],
            'opens_at' => [
                'type' => 'time',
                'required' => true,
            ],
            'closes_at' => [
                'type' => 'time',
                'required' => true,
            ],
        ],
        'columns' => ['place_id', 'weekday', 'opens_at', 'closes_at'],
    ],
    'Package' => [
        'editable' => true,
        'group' => 'Packages',
        'fields' => [
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'description' => [
                'type' => 'text',
                'required' => false,
            ],
            'price_riyal' => [
                'type' => 'money',
                'required' => true,
            ],
            'benefit_type' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'period_access' => 'Period Access',
                    'session_credits' => 'Session Credits',
                ],
            ],
            'validity_days' => [
                'type' => 'integer',
                'required' => true,
            ],
            'session_count' => [
                'type' => 'integer',
                'required' => false,
            ],
            'session_duration_minutes' => [
                'type' => 'integer',
                'required' => false,
            ],
            'is_active' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
        ],
        'columns' => ['name', 'place_id', 'price_riyal', 'is_active', 'description', 'benefit_type'],
    ],
    'Resource' => [
        'editable' => true,
        'group' => 'Availability',
        'fields' => [
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'is_active' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
            'slot_interval_minutes' => [
                'type' => 'integer',
                'required' => true,
                'default' => 30,
            ],
        ],
        'columns' => ['name', 'place_id', 'is_active', 'slot_interval_minutes'],
    ],
    'PackageResource' => [
        'editable' => true,
        'group' => 'Packages',
        'fields' => [
            'package_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'package',
                'title' => 'name',
            ],
            'resource_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'resource',
                'title' => 'name',
            ],
        ],
        'columns' => ['resource_id', 'package_id'],
    ],
    'ResourceAvailabilityRule' => [
        'editable' => true,
        'group' => 'Availability',
        'fields' => [
            'resource_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'resource',
                'title' => 'name',
            ],
            'weekday' => [
                'type' => 'smallInteger',
                'required' => true,
            ],
            'starts_at' => [
                'type' => 'time',
                'required' => true,
            ],
            'ends_at' => [
                'type' => 'time',
                'required' => true,
            ],
        ],
        'columns' => ['resource_id', 'weekday', 'starts_at', 'ends_at'],
    ],
    'ResourceAvailabilityException' => [
        'editable' => true,
        'group' => 'Availability',
        'fields' => [
            'resource_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'resource',
                'title' => 'name',
            ],
            'date' => [
                'type' => 'date',
                'required' => true,
            ],
            'is_closed' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
            'starts_at' => [
                'type' => 'time',
                'required' => false,
            ],
            'ends_at' => [
                'type' => 'time',
                'required' => false,
            ],
            'reason' => [
                'type' => 'string',
                'required' => false,
            ],
        ],
        'columns' => ['resource_id', 'date', 'starts_at', 'is_closed', 'ends_at', 'reason'],
    ],
    'ResourceBookingOption' => [
        'editable' => true,
        'group' => 'Availability',
        'fields' => [
            'resource_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'resource',
                'title' => 'name',
            ],
            'duration_minutes' => [
                'type' => 'integer',
                'required' => true,
            ],
            'is_active' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
        ],
        'columns' => ['resource_id', 'is_active', 'duration_minutes'],
    ],
    'ResourcePriceRule' => [
        'editable' => true,
        'group' => 'Availability',
        'fields' => [
            'resource_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'resource',
                'title' => 'name',
            ],
            'weekday' => [
                'type' => 'smallInteger',
                'required' => true,
            ],
            'starts_at' => [
                'type' => 'time',
                'required' => true,
            ],
            'ends_at' => [
                'type' => 'time',
                'required' => true,
            ],
            'duration_minutes' => [
                'type' => 'integer',
                'required' => true,
            ],
            'price_riyal' => [
                'type' => 'money',
                'required' => true,
            ],
        ],
        'columns' => ['resource_id', 'price_riyal', 'weekday', 'starts_at', 'ends_at', 'duration_minutes'],
    ],
    'Booking' => [
        'editable' => false,
        'group' => 'Bookings',
        'fields' => [
            'reference' => [
                'type' => 'uuid',
                'required' => true,
            ],
            'user_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'type' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'package' => 'Package',
                    'slot' => 'Slot',
                ],
            ],
            'status' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'pending' => 'Pending',
                    'confirmed' => 'Confirmed',
                    'completed' => 'Completed',
                    'cancelled' => 'Cancelled',
                    'expired' => 'Expired',
                ],
                'default' => 'pending',
            ],
            'subtotal_riyal' => [
                'type' => 'money',
                'required' => true,
            ],
            'tax_riyal' => [
                'type' => 'money',
                'required' => true,
                'default' => 0,
            ],
            'total_riyal' => [
                'type' => 'money',
                'required' => true,
            ],
            'currency' => [
                'type' => 'char',
                'required' => true,
                'default' => 'SAR',
            ],
            'cancellation_policy_snapshot' => [
                'type' => 'text',
                'required' => false,
            ],
            'cancellation_notice_hours_snapshot' => [
                'type' => 'unsignedInteger',
                'required' => true,
                'default' => 12,
            ],
            'notes' => [
                'type' => 'text',
                'required' => false,
            ],
            'idempotency_key' => [
                'type' => 'string',
                'required' => true,
            ],
            'cancelled_at' => [
                'type' => 'timestampTz',
                'required' => false,
            ],
        ],
        'columns' => ['place_id', 'user_id', 'reference', 'status', 'total_riyal', 'type'],
    ],
    'SlotBooking' => [
        'editable' => false,
        'group' => 'Bookings',
        'fields' => [
            'booking_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'booking',
                'title' => 'id',
            ],
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'resource_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'resource',
                'title' => 'name',
            ],
            'starts_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'ends_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'hold_expires_at' => [
                'type' => 'timestampTz',
                'required' => false,
            ],
            'blocks_availability' => [
                'type' => 'boolean',
                'required' => true,
                'default' => true,
            ],
        ],
        'columns' => ['place_id', 'resource_id', 'starts_at', 'booking_id', 'ends_at', 'hold_expires_at'],
    ],
    'PackageBooking' => [
        'editable' => false,
        'group' => 'Packages',
        'fields' => [
            'booking_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'booking',
                'title' => 'id',
            ],
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'package_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'package',
                'title' => 'name',
            ],
            'name_snapshot' => [
                'type' => 'string',
                'required' => true,
            ],
            'description_snapshot' => [
                'type' => 'text',
                'required' => false,
            ],
            'benefit_type_snapshot' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'period_access' => 'Period Access',
                    'session_credits' => 'Session Credits',
                ],
            ],
            'validity_days_snapshot' => [
                'type' => 'integer',
                'required' => true,
            ],
            'session_count_snapshot' => [
                'type' => 'integer',
                'required' => false,
            ],
            'session_duration_minutes_snapshot' => [
                'type' => 'integer',
                'required' => false,
            ],
        ],
        'columns' => ['place_id', 'booking_id', 'package_id', 'name_snapshot', 'description_snapshot', 'benefit_type_snapshot'],
    ],
    'CustomerPackage' => [
        'editable' => false,
        'group' => 'Packages',
        'fields' => [
            'user_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'package_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'package',
                'title' => 'name',
            ],
            'package_booking_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'packageBooking',
                'title' => 'id',
            ],
            'status' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'active' => 'Active',
                    'expired' => 'Expired',
                    'cancelled' => 'Cancelled',
                ],
                'default' => 'active',
            ],
            'activated_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'expires_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'remaining_sessions' => [
                'type' => 'integer',
                'required' => false,
            ],
        ],
        'columns' => ['user_id', 'status', 'package_id', 'package_booking_id', 'activated_at', 'expires_at'],
    ],
    'PackageUsage' => [
        'editable' => false,
        'group' => 'Packages',
        'fields' => [
            'customer_package_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'customerPackage',
                'title' => 'id',
            ],
            'slot_booking_id' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'slotBooking',
                'title' => 'id',
            ],
            'sessions_used' => [
                'type' => 'integer',
                'required' => true,
                'default' => 1,
            ],
            'used_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'reversed_at' => [
                'type' => 'timestampTz',
                'required' => false,
            ],
        ],
        'columns' => ['customer_package_id', 'slot_booking_id', 'sessions_used', 'used_at', 'reversed_at'],
    ],
    'BookingStatusHistory' => [
        'editable' => false,
        'group' => 'Bookings',
        'fields' => [
            'booking_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'booking',
                'title' => 'id',
            ],
            'changed_by' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'actor',
                'title' => 'email',
            ],
            'from_status' => [
                'type' => 'string',
                'required' => false,
            ],
            'to_status' => [
                'type' => 'string',
                'required' => true,
            ],
            'reason' => [
                'type' => 'text',
                'required' => false,
            ],
        ],
        'columns' => ['booking_id', 'changed_by', 'from_status', 'to_status', 'reason'],
    ],
    'Payment' => [
        'editable' => false,
        'group' => 'Finance',
        'fields' => [
            'booking_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'booking',
                'title' => 'id',
            ],
            'provider' => [
                'type' => 'string',
                'required' => true,
            ],
            'provider_reference' => [
                'type' => 'string',
                'required' => false,
            ],
            'status' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'pending' => 'Pending',
                    'paid' => 'Paid',
                    'failed' => 'Failed',
                    'partially_refunded' => 'Partially Refunded',
                    'refunded' => 'Refunded',
                ],
                'default' => 'pending',
            ],
            'amount_riyal' => [
                'type' => 'money',
                'required' => true,
            ],
            'currency' => [
                'type' => 'char',
                'required' => true,
                'default' => 'SAR',
            ],
            'idempotency_key' => [
                'type' => 'uuid',
                'required' => true,
            ],
            'paid_at' => [
                'type' => 'timestampTz',
                'required' => false,
            ],
        ],
        'columns' => ['status', 'amount_riyal', 'booking_id', 'provider', 'provider_reference', 'currency'],
    ],
    'Refund' => [
        'editable' => false,
        'group' => 'Finance',
        'fields' => [
            'payment_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'payment',
                'title' => 'id',
            ],
            'amount_riyal' => [
                'type' => 'money',
                'required' => true,
            ],
            'status' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'pending' => 'Pending',
                    'succeeded' => 'Succeeded',
                    'failed' => 'Failed',
                ],
                'default' => 'pending',
            ],
            'provider_reference' => [
                'type' => 'string',
                'required' => false,
            ],
            'reason' => [
                'type' => 'text',
                'required' => false,
            ],
        ],
        'columns' => ['status', 'amount_riyal', 'payment_id', 'provider_reference', 'reason'],
    ],
    'PaymentWebhookEvent' => [
        'editable' => false,
        'group' => 'Finance',
        'fields' => [
            'provider' => [
                'type' => 'string',
                'required' => true,
            ],
            'event_id' => [
                'type' => 'string',
                'required' => true,
            ],
            'payment_id' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'payment',
                'title' => 'id',
            ],
            'payload' => [
                'type' => 'jsonb',
                'required' => true,
            ],
            'processed_at' => [
                'type' => 'timestampTz',
                'required' => false,
            ],
        ],
        'columns' => ['provider', 'event_id', 'payment_id', 'payload', 'processed_at'],
    ],
    'Favorite' => [
        'editable' => false,
        'group' => 'Customers',
        'fields' => [
            'user_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
        ],
        'columns' => ['place_id', 'user_id'],
    ],
    'Review' => [
        'editable' => false,
        'group' => 'Customers',
        'fields' => [
            'user_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'place_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'place',
                'title' => 'name',
            ],
            'booking_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'booking',
                'title' => 'id',
            ],
            'rating' => [
                'type' => 'smallInteger',
                'required' => true,
            ],
            'comment' => [
                'type' => 'text',
                'required' => true,
            ],
            'status' => [
                'type' => 'enum',
                'required' => true,
                'options' => [
                    'pending' => 'Pending',
                    'published' => 'Published',
                    'hidden' => 'Hidden',
                ],
                'default' => 'pending',
            ],
        ],
        'columns' => ['place_id', 'user_id', 'status', 'rating', 'booking_id', 'comment'],
    ],
    'ReviewReply' => [
        'editable' => false,
        'group' => 'Customers',
        'fields' => [
            'review_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'review',
                'title' => 'id',
            ],
            'user_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'body' => [
                'type' => 'text',
                'required' => true,
            ],
        ],
        'columns' => ['user_id', 'review_id', 'body'],
    ],
    'AccessPass' => [
        'editable' => false,
        'group' => 'Customers',
        'fields' => [
            'booking_id' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'booking',
                'title' => 'id',
            ],
            'customer_package_id' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'customerPackage',
                'title' => 'id',
            ],
            'token_hash' => [
                'type' => 'string',
                'required' => true,
            ],
            'valid_from' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'valid_until' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
            'revoked_at' => [
                'type' => 'timestampTz',
                'required' => false,
            ],
        ],
        'columns' => ['booking_id', 'customer_package_id', 'token_hash', 'valid_from', 'valid_until', 'revoked_at'],
    ],
    'CheckIn' => [
        'editable' => false,
        'group' => 'Customers',
        'fields' => [
            'access_pass_id' => [
                'type' => 'foreignId',
                'required' => true,
                'relationship' => 'accessPass',
                'title' => 'id',
            ],
            'verified_by' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'verifier',
                'title' => 'email',
            ],
            'checked_in_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
        ],
        'columns' => ['access_pass_id', 'verified_by', 'checked_in_at'],
    ],
    'AuditLog' => [
        'editable' => false,
        'group' => 'Customers',
        'fields' => [
            'user_id' => [
                'type' => 'foreignId',
                'required' => false,
                'relationship' => 'user',
                'title' => 'email',
            ],
            'action' => [
                'type' => 'string',
                'required' => true,
            ],
            'subject_type' => [
                'type' => 'string',
                'required' => true,
            ],
            'changes' => [
                'type' => 'jsonb',
                'required' => false,
            ],
            'ip_address' => [
                'type' => 'string',
                'required' => false,
            ],
            'created_at' => [
                'type' => 'timestampTz',
                'required' => true,
            ],
        ],
        'columns' => ['user_id', 'action', 'subject_type', 'changes', 'ip_address', 'created_at'],
    ],
    'User' => [
        'editable' => true,
        'group' => 'Customers',
        'fields' => [
            'name' => [
                'type' => 'string',
                'required' => true,
            ],
            'email' => [
                'type' => 'email',
                'required' => true,
                'unique' => true,
            ],
            'phone' => [
                'type' => 'string',
                'required' => false,
            ],
            'password' => [
                'type' => 'password',
                'required' => false,
            ],
        ],
        'columns' => ['name', 'email', 'phone', 'is_admin', 'is_active'],
    ],
];
