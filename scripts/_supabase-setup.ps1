$ErrorActionPreference = "Stop"
$projectRef = "kdhwaqckkvfzgmzyqipi"
$supabaseUrl = "https://$projectRef.supabase.co"

$envLines = Get-Content .env.local
$tokenLine = $envLines | Where-Object { $_ -match "^SUPABASE_ACCESS_TOKEN=" } | Select-Object -First 1
if (-not $tokenLine) {
    Write-Error "SUPABASE_ACCESS_TOKEN not found in .env.local. Save the file and retry."
    exit 1
}

$env:SUPABASE_ACCESS_TOKEN = $tokenLine -replace "^SUPABASE_ACCESS_TOKEN=", ""

& mise exec supabase@2.104.0 -- supabase login --token $env:SUPABASE_ACCESS_TOKEN | Out-Null
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

& mise exec task@3.50.0 -- task db:link "SUPABASE_PROJECT_REF=$projectRef"
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$json = & mise exec supabase@2.104.0 -- supabase projects api-keys --project-ref $projectRef -o json
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$keys = $json | ConvertFrom-Json
$publishable = ($keys | Where-Object { $_.name -eq "anon" -or $_.name -eq "publishable" } | Select-Object -First 1).api_key
if (-not $publishable) {
    Write-Error "Publishable key not found"
    exit 1
}

@(
    "NEXT_PUBLIC_SUPABASE_URL=$supabaseUrl"
    "NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=$publishable"
    "SUPABASE_PROJECT_REF=$projectRef"
) | Set-Content -Path .env.local

Write-Output "Supabase configured and linked to $projectRef"
