<?php

namespace App\Observers;

use App\Models\AuditLog;
use Illuminate\Database\Eloquent\Model;

class AuditObserver
{
    public function created(Model $model): void
    {
        $this->record($model, 'created', $model->getAttributes());
    }

    public function updated(Model $model): void
    {
        $this->record($model, 'updated', $model->getChanges());
    }

    public function deleted(Model $model): void
    {
        $this->record($model, 'deleted', []);
    }

    private function record(Model $model, string $action, array $changes): void
    {
        $changes = array_diff_key($changes, array_flip(['password', 'remember_token', 'token_hash', 'payload']));
        AuditLog::create(['user_id' => auth()->id(), 'action' => $action, 'subject_type' => $model->getMorphClass(), 'subject_id' => $model->getKey(), 'changes' => $changes, 'ip_address' => app()->runningInConsole() ? null : request()->ip()]);
    }
}
