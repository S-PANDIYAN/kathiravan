# Live check: creates two temporary Firebase users and deletes their test data.
$ErrorActionPreference = 'Stop'
$project = 'kathiravan-7be66'
$config = Get-Content -LiteralPath "$PSScriptRoot/../android/app/google-services.json" -Raw | ConvertFrom-Json
if ($config.project_info.project_id -ne $project) { throw 'Unexpected Firebase project' }
if ($env:FIREBASE_AUTH_EMULATOR_HOST -or $env:FIRESTORE_EMULATOR_HOST) { throw 'Unset emulator hosts for this check' }
$client = $config.client | Where-Object { $_.client_info.android_client_info.package_name -eq 'com.kathiravan.kathiravan' }
if (!$client.api_key[0].current_key) { throw 'Missing Android client configuration' }
$env:FIREBASE_PROJECT_ID = $project
$env:FIREBASE_WEB_API_KEY = $client.api_key[0].current_key
$env:CHECK_LIVE_STAGE2 = '1'
uv run --directory $PSScriptRoot --locked pytest -q --tb=short tests/test_live_stage2.py
exit $LASTEXITCODE
