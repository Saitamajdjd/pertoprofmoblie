param([switch]$TestRules, [switch]$TestBrave)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
if (-not (Get-Command java -ErrorAction SilentlyContinue)) {
    $portableJava = Get-ChildItem (Join-Path $projectRoot '.tools/java21') -Filter java.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $portableJava) { throw 'Java 21 ausente. Instale o Java 21 para executar os emuladores.' }
    $env:JAVA_HOME = Split-Path (Split-Path $portableJava.FullName -Parent) -Parent
    $env:PATH = (Join-Path $env:JAVA_HOME 'bin') + ';' + $env:PATH
}
$env:XDG_CONFIG_HOME = Join-Path $projectRoot '.tools/firebase-config'
$env:FIREBASE_EMULATORS_PATH = Join-Path $projectRoot '.tools/firebase-emulators'
Push-Location $projectRoot
try {
    if ($TestRules) { & npm run test:rules }
    elseif ($TestBrave) { & npm run test:brave }
    else { & npm run emulators }
    exit $LASTEXITCODE
} finally { Pop-Location }
