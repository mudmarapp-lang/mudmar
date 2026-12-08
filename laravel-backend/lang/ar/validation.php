<?php

return [
    'required' => 'حقل :attribute مطلوب.',
    'required_if' => 'حقل :attribute مطلوب عندما تكون قيمة :other هي :value.',
    'string' => 'يجب أن يكون :attribute نصاً.',
    'integer' => 'يجب أن يكون :attribute عدداً صحيحاً بدون كسور.',
    'numeric' => 'يجب أن يكون :attribute رقماً.',
    'boolean' => 'يجب أن تكون قيمة :attribute نعم أو لا.',
    'email' => 'يجب إدخال بريد إلكتروني صحيح في :attribute.',
    'unique' => 'قيمة :attribute مستخدمة مسبقاً.',
    'exists' => 'قيمة :attribute المحددة غير موجودة.',
    'in' => 'قيمة :attribute المحددة غير صالحة.',
    'regex' => 'صيغة :attribute غير صالحة.',
    'confirmed' => 'تأكيد :attribute غير متطابق.',
    'date' => 'يجب إدخال تاريخ صحيح في :attribute.',
    'date_format' => 'يجب أن يطابق :attribute التنسيق :format.',
    'min' => ['numeric' => 'يجب ألا تقل قيمة :attribute عن :min.', 'string' => 'يجب ألا يقل :attribute عن :min أحرف.', 'array' => 'يجب أن يحتوي :attribute على :min عناصر على الأقل.'],
    'max' => ['numeric' => 'يجب ألا تزيد قيمة :attribute عن :max.', 'string' => 'يجب ألا يزيد :attribute عن :max أحرف.', 'array' => 'يجب ألا يزيد عدد عناصر :attribute عن :max.'],
    'password' => ['mixed' => 'يجب أن تحتوي كلمة المرور على أحرف كبيرة وصغيرة.', 'numbers' => 'يجب أن تحتوي كلمة المرور على رقم واحد على الأقل.'],
    'attributes' => (require __DIR__.'/admin.php')['fields'],
];
