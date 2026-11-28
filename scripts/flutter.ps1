param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$FlutterArguments
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$flutterSdk = Join-Path $projectRoot '.tools/flutter'
if (-not (Test-Path (Join-Path $flutterSdk 'bin/flutter.bat'))) {
    throw 'SDK local ausente. Configure Flutter no PATH e use os comandos flutter normalmente.'
}

# Somente o ambiente deste processo muda; nada é gravado no perfil global.
$defaultAndroidSdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
if (-not $env:ANDROID_HOME -and (Test-Path $defaultAndroidSdk)) {
    $env:ANDROID_HOME = $defaultAndroidSdk
}
$env:APPDATA = Join-Path $projectRoot '.tools/state/roaming'
$env:LOCALAPPDATA = Join-Path $projectRoot '.tools/state/local'
$env:PUB_CACHE = Join-Path $projectRoot '.tools/pub-cache'
$env:FLUTTER_ROOT = $flutterSdk
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:CI = 'true'
$env:PATH = (Join-Path $flutterSdk 'bin') + ';' + $env:PATH
New-Item -ItemType Directory -Force $env:APPDATA, $env:LOCALAPPDATA | Out-Null
Push-Location $projectRoot
try {
    & (Join-Path $flutterSdk 'bin/flutter.bat') --no-version-check @FlutterArguments
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
