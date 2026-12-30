param(
    [ValidateSet('Release', 'Debug')]
    [string]$Mode = 'Release',
    [string]$Lazarus = 'C:\lazarus'
)
$ErrorActionPreference = 'Stop'
$previousProfile = $env:APPDATA
Push-Location $PSScriptRoot
try {
    & "$Lazarus\lazbuild.exe" "--build-mode=$Mode" ImmichScreensaver.lpi
    if ($LASTEXITCODE) { throw 'Screensaver build failed' }

    New-Item -ItemType Directory -Force lib/test-profile | Out-Null
    & "$Lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe" -B -Cr -Co -FUlib -FElib photo_tests.lpr
    if ($LASTEXITCODE) { throw 'Test build failed' }
    $env:APPDATA = (Resolve-Path lib/test-profile).Path
    & .\lib\photo_tests.exe
    if ($LASTEXITCODE) { throw 'Photo tests failed' }
} finally {
    $env:APPDATA = $previousProfile
    Pop-Location
}
