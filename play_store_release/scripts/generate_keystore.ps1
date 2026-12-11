<#
.SYNOPSIS
Generates an Android upload keystore (.jks) and writes brain_builders_abacus/android/key.properties.
#>
[CmdletBinding()]
param(
    [string]$KeyAlias = "upload",
    [int]$ValidityDays = 10000
)

$ErrorActionPreference = "Stop"

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$AndroidDir = Join-Path $RepoRoot "brain_builders_abacus\android"
$KeystorePath = Join-Path $AndroidDir "app\upload-keystore.jks"
$KeyPropertiesPath = Join-Path $AndroidDir "key.properties"

function Find-Keytool {
    $cmd = Get-Command keytool -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $candidates = @(
        "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe",
        "C:\Program Files\Android\Android Studio\jre\bin\keytool.exe"
    )
    foreach ($dir in @("C:\Program Files\Java", "C:\Program Files\Eclipse Adoptium", "C:\Program Files\Microsoft")) {
        if (Test-Path $dir) {
            $found = Get-ChildItem -Path $dir -Filter "keytool.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found) { $candidates += $found.FullName }
        }
    }

    foreach ($path in $candidates) {
        if (Test-Path $path) { return $path }
    }
    return $null
}

$Keytool = Find-Keytool
if (-not $Keytool) {
    Write-Error "keytool.exe was not found. Install JDK 17 or Android Studio and ensure keytool is on PATH."
}

if (Test-Path $KeystorePath) {
    Write-Error "Keystore already exists at $KeystorePath. Refusing to overwrite an existing signing key!"
}

$StorePassSecure = Read-Host "Enter a NEW keystore password (min 6 chars)" -AsSecureString
$KeyPassSecure = Read-Host "Enter key password (press Enter to use same password)" -AsSecureString

$Bstr1 = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($StorePassSecure)
$StorePass = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($Bstr1)
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr1)

$Bstr2 = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($KeyPassSecure)
$KeyPass = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($Bstr2)
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($Bstr2)

if ([string]::IsNullOrEmpty($KeyPass)) {
    $KeyPass = $StorePass
}

$CommonName = Read-Host "Certificate Name (CN, e.g. Brain Builders)"
$Org = Read-Host "Organization (O, e.g. Brain Builders Academy)"
$Country = Read-Host "2-letter Country Code (C, e.g. IN or US)"

$DName = "CN=$CommonName, O=$Org, C=$Country"

Write-Host "Generating upload keystore at $KeystorePath ..." -ForegroundColor Cyan
& $Keytool -genkey -v `
    -keystore $KeystorePath `
    -storetype JKS `
    -keyalg RSA `
    -keysize 2048 `
    -validity $ValidityDays `
    -alias $KeyAlias `
    -storepass $StorePass `
    -keypass $KeyPass `
    -dname $DName

if ($LASTEXITCODE -ne 0) {
    Write-Error "keytool failed with exit code $LASTEXITCODE"
}

$PropsContent = @"
storePassword=$StorePass
keyPassword=$KeyPass
keyAlias=$KeyAlias
storeFile=upload-keystore.jks
"@

Set-Content -Path $KeyPropertiesPath -Value $PropsContent -Encoding ASCII

Write-Host ""
Write-Host "SUCCESS!" -ForegroundColor Green
Write-Host "Keystore created:       $KeystorePath"
Write-Host "key.properties written: $KeyPropertiesPath"
Write-Host "IMPORTANT: Back up upload-keystore.jks and your passwords securely. Never commit them to Git." -ForegroundColor Yellow
