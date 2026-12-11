<#
.SYNOPSIS
Validates release readiness and builds the signed Play Store AAB (and optional test APK).
#>
[CmdletBinding()]
param(
    [switch]$BuildApk,
    [string]$GoogleWebClientId = $env:GOOGLE_WEB_CLIENT_ID
)

$ErrorActionPreference = "Stop"

$ReleaseFolder = Resolve-Path (Join-Path $PSScriptRoot "..")
$RepoRoot = Resolve-Path (Join-Path $ReleaseFolder "..")
$AppDir = Join-Path $RepoRoot "brain_builders_abacus"
$ManifestPath = Join-Path $AppDir "android\app\src\main\AndroidManifest.xml"
$KeyPropertiesPath = Join-Path $AppDir "android\key.properties"
$OutputDir = Join-Path $ReleaseFolder "output"

# 1. Ensure Java / JAVA_HOME is available if JDK was recently installed
if (-not $env:JAVA_HOME -or -not (Get-Command java -ErrorAction SilentlyContinue)) {
    foreach ($dir in @("C:\Program Files\Eclipse Adoptium", "C:\Program Files\Java", "C:\Program Files\Microsoft")) {
        if (Test-Path $dir) {
            $jdkDir = Get-ChildItem -Path $dir -Directory | Sort-Object Name -Descending | Select-Object -First 1
            if ($jdkDir -and (Test-Path (Join-Path $jdkDir.FullName "bin\java.exe"))) {
                $env:JAVA_HOME = $jdkDir.FullName
                $env:Path = (Join-Path $jdkDir.FullName "bin") + ";" + $env:Path
                break
            }
        }
    }
}

# 2. Check Flutter CLI
$FlutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
if (-not $FlutterCmd) {
    Write-Error "Flutter CLI was not found on PATH. Install Flutter (https://docs.flutter.dev/get-started/install/windows) and reopen PowerShell."
}

# 2. Check key.properties
if (-not (Test-Path $KeyPropertiesPath)) {
    Write-Error "Missing $KeyPropertiesPath. Run .\generate_keystore.ps1 first."
}

# 3. Pre-flight check for INTERNET permission
$ManifestContent = Get-Content -Path $ManifestPath -Raw
if ($ManifestContent -notmatch 'android\.permission\.INTERNET') {
    Write-Error "INTERNET permission is missing from $ManifestPath. Copy templates\AndroidManifest.xml or add <uses-permission android:name=`"android.permission.INTERNET`"/> before building."
}

# 4. Warn if in-app APK downloader is still present
$ApiServicePath = Join-Path $AppDir "lib\services\api_service.dart"
if ((Get-Content -Path $ApiServicePath -Raw) -match 'downloadAndInstallApkInApp') {
    Write-Warning "lib\services\api_service.dart still contains downloadAndInstallApkInApp. Remove or disable in-app APK installation before submitting to Google Play!"
}

Push-Location $AppDir
try {
    Write-Host "Running flutter pub get..." -ForegroundColor Cyan
    flutter pub get
    if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed." }

    $dartDefines = @()
    if (-not [string]::IsNullOrWhiteSpace($GoogleWebClientId)) {
        $dartDefines += "--dart-define=GOOGLE_WEB_CLIENT_ID=$GoogleWebClientId"
    } else {
        Write-Warning "GOOGLE_WEB_CLIENT_ID was not passed. Google Sign-In will show a configuration notice unless set in ApiService.googleServerClientId or passed via -GoogleWebClientId."
    }

    Write-Host "Building signed Play Store App Bundle (.aab)..." -ForegroundColor Cyan
    flutter build appbundle --release @dartDefines
    if ($LASTEXITCODE -ne 0) { throw "flutter build appbundle failed." }

    New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
    $AabSource = Join-Path $AppDir "build\app\outputs\bundle\release\app-release.aab"
    $AabDest = Join-Path $OutputDir "app-release.aab"
    Copy-Item -Path $AabSource -Destination $AabDest -Force
    Write-Host "AAB copied to: $AabDest" -ForegroundColor Green

    if ($BuildApk) {
        Write-Host "Building signed release APK for local testing..." -ForegroundColor Cyan
        flutter build apk --release @dartDefines
        if ($LASTEXITCODE -ne 0) { throw "flutter build apk failed." }

        $ApkSource = Join-Path $AppDir "build\app\outputs\apk\release\app-release.apk"
        $ApkDest = Join-Path $OutputDir "app-release.apk"
        Copy-Item -Path $ApkSource -Destination $ApkDest -Force
        Write-Host "APK copied to: $ApkDest" -ForegroundColor Green
    }
}
finally {
    Pop-Location
}
