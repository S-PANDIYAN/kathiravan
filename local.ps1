# Run emulators and api in separate PowerShell processes. Use test once both emulators are ready.
param(
    [Parameter(Mandatory)]
    [ValidateSet('emulators', 'api', 'test')]
    [string]$Target
)

$ErrorActionPreference = 'Stop'
$env:FIREBASE_PROJECT_ID = 'demo-kathiravan'
if ($Target -eq 'emulators') {
    Set-Location $PSScriptRoot
    $env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
    $env:Path = "$env:JAVA_HOME\bin;$env:Path"
    $env:JAVA_TOOL_OPTIONS = '-Xmx512m'
    npx.cmd --yes firebase-tools emulators:start --only 'auth,firestore' --project $env:FIREBASE_PROJECT_ID
    exit $LASTEXITCODE
}

Set-Location "$PSScriptRoot\backend"
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
if ($Target -eq 'test') {
    $env:RUN_FIREBASE_EMULATOR_TESTS = '1'
    uv run --locked pytest -q tests/test_emulator.py
} else {
    uv run --locked uvicorn app.main:app --host 127.0.0.1 --port 8000
}
exit $LASTEXITCODE
