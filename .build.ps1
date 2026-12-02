<#
.SYNOPSIS
    Builds GRIDLOCK — Underground Empire Android APK using Godot 4.7.2.
.PARAMETER Configuration
    Release (default) or Debug.
.PARAMETER Deploy
    If specified, installs and launches the APK on a connected Android device/emulator via adb.
#>
param(
    [ValidateSet("Release", "Debug")]
    [string]$Configuration = "Release",
    [switch]$Deploy
)

Clear-Host

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot
$GodotProject = Join-Path $ProjectRoot "gridlock"
$BuildsDir = Join-Path $ProjectRoot "builds"
New-Item -ItemType Directory -Force -Path $BuildsDir | Out-Null

# Locate Godot 4 console binary
$GodotCandidates = @(
    "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
    "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64.exe"
)
$GodotExe = $GodotCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $GodotExe) {
    Write-Error "Godot 4.7.2 executable not found. Expected in $env:LOCALAPPDATA\Programs\Godot"
    exit 1
}

# Ensure Android SDK / Java env vars are visible to Godot
$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk"
if (Test-Path $AndroidSdk) {
    $env:ANDROID_HOME = $AndroidSdk
    $env:ANDROID_SDK_ROOT = $AndroidSdk
}
$JbrHome = "C:\Program Files\Android\Android Studio\jbr"
if (Test-Path $JbrHome) {
    $env:JAVA_HOME = $JbrHome
}

# Ensure debug keystore exists for local APK signing
$DebugKeystore = "$env:USERPROFILE\.android\debug.keystore"
if (-not (Test-Path $DebugKeystore)) {
    New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.android" | Out-Null
    $Keytool = Join-Path $JbrHome "bin\keytool.exe"
    if (Test-Path $Keytool) {
        Write-Host "Creating Android debug keystore..." -ForegroundColor Cyan
        & $Keytool -genkey -v -keystore $DebugKeystore -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=xCONFLiCTiONx Studios,C=US"
    }
}

# Ensure Godot editor settings point to Android SDK & debug keystore
$EditorSettingsDir = "$env:APPDATA\Godot"
$EditorSettingsFile = Join-Path $EditorSettingsDir "editor_settings-4.7.tres"
if (-not (Test-Path $EditorSettingsFile)) {
    New-Item -ItemType Directory -Force -Path $EditorSettingsDir | Out-Null
    $sdkFwd = $AndroidSdk.Replace('\', '/')
    $ksFwd = $DebugKeystore.Replace('\', '/')
    $jbrFwd = $JbrHome.Replace('\', '/')
    @"
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$sdkFwd"
export/android/java_sdk_path = "$jbrFwd"
export/android/debug_keystore = "$ksFwd"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
"@ | Set-Content -Path $EditorSettingsFile -Encoding UTF8
}

# Step 1: Import project assets headlessly
Write-Host "Importing Godot 4 assets..." -ForegroundColor Cyan
& $GodotExe --headless --path $GodotProject --import --quit
if ($LASTEXITCODE -ne 0) {
    Write-Warning "Godot --import exited with code $LASTEXITCODE (continuing to export check)."
}

# Step 2: Export Android APK
$ApkName = if ($Configuration -eq "Release") { "GRIDLOCK-Android-Release.apk" } else { "GRIDLOCK-Android-Debug.apk" }
$ApkPath = Join-Path $BuildsDir $ApkName
$ExportFlag = if ($Configuration -eq "Release") { "--export-release" } else { "--export-debug" }

Write-Host "Exporting $Configuration Android APK -> $ApkPath" -ForegroundColor Cyan
& $GodotExe --headless --path $GodotProject $ExportFlag "Android" $ApkPath
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $ApkPath)) {
    Write-Error "Android APK export failed (exit $LASTEXITCODE)."
    exit 1
}

$ApkSizeMB = [Math]::Round((Get-Item $ApkPath).Length / 1MB, 2)
Write-Host "SUCCESS: Built $ApkPath ($ApkSizeMB MB)" -ForegroundColor Green

if ($Deploy) {
    $Adb = Join-Path $AndroidSdk "platform-tools\adb.exe"
    if (-not (Test-Path $Adb)) {
        Write-Error "adb.exe not found at $Adb"
        exit 1
    }
    Write-Host "Installing APK on Android device..." -ForegroundColor Cyan
    & $Adb install -r $ApkPath
    if ($LASTEXITCODE -ne 0) { exit 1 }
    Write-Host "Launching GRIDLOCK..." -ForegroundColor Cyan
    & $Adb shell monkey -p com.xconflictionx.gridlock -c android.intent.category.LAUNCHER 1
}
