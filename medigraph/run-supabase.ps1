param([string] $DeviceId)

if (-not (Test-Path -LiteralPath 'supabase.runtime.json')) {
  throw 'Missing supabase.runtime.json. Create it from the Supabase project URL and publishable key.'
}

if ([string]::IsNullOrWhiteSpace($DeviceId)) {
  flutter run --dart-define-from-file=supabase.runtime.json
} else {
  flutter run -d $DeviceId --dart-define-from-file=supabase.runtime.json
}
