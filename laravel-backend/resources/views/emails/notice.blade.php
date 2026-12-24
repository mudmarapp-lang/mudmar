@extends('emails.layouts.brand')
@section('title'){{ $heading }}@endsection
@section('preheader'){{ $contentText }}@endsection
@section('content')
    <h1 class="email-heading" style="margin:0 0 16px; color:#163C35; font-size:30px;">{{ $heading }}</h1>
    <p style="white-space:pre-line;">{{ $contentText }}</p>
@endsection
