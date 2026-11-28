param(
    [switch]$Install,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$FlutterFireArguments
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$flutterSdk = Join-Path $projectRoot '.tools/flutter'
$dartTool = Join-Path $flutterSdk 'bin/cache/dart-sdk/bin/dart.exe'
if (-not (Test-Path -LiteralPath $dartTool)) { throw 'SDK Flutter local ausente.' }
$env:PUB_CACHE = Join-Path $projectRoot '.tools/pub-cache'
$env:APPDATA = Join-Path $projectRoot '.tools/state/roaming'
$env:LOCALAPPDATA = Join-Path $projectRoot '.tools/state/local'
$env:FLUTTER_ROOT = $flutterSdk
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:PATH = (Join-Path $flutterSdk 'bin') + ';' + (Join-Path $projectRoot 'node_modules/.bin') + ';' + $env:PATH
# Confia neste SDK só neste processo, sem alterar o Git global.
$env:GIT_CONFIG_COUNT = '1'
$env:GIT_CONFIG_KEY_0 = 'safe.directory'
$env:GIT_CONFIG_VALUE_0 = $flutterSdk.Replace('\', '/')
Push-Location $projectRoot
try {
    if ($Install) { & $dartTool pub global activate flutterfire_cli }
    else { & $dartTool pub global run flutterfire_cli:flutterfire @FlutterFireArguments }
    exit $LASTEXITCODE
} finally { Pop-Location }
