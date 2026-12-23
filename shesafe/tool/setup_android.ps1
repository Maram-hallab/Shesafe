# Prepares the android/ folder created by `flutter create` for SheSafe.
# Run once from the project folder, in PowerShell:
#     powershell -ExecutionPolicy Bypass -File tool\setup_android.ps1
# Adds the permissions (location, notifications, foreground service),
# lets the app open the SMS / phone / browser apps, and names it "SheSafe".
# Safe to run several times.

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$manifest = Join-Path $root "android\app\src\main\AndroidManifest.xml"

if (-not (Test-Path $manifest)) {
    Write-Host "ERREUR : android\ introuvable. Lancez d'abord :" -ForegroundColor Red
    Write-Host "  flutter create . --org tn.supcom --platforms android --project-name shesafe"
    exit 1
}

$t = [IO.File]::ReadAllText($manifest)

$perms = "INTERNET","ACCESS_FINE_LOCATION","ACCESS_COARSE_LOCATION","FOREGROUND_SERVICE",
         "FOREGROUND_SERVICE_LOCATION","POST_NOTIFICATIONS","WAKE_LOCK","VIBRATE"
$add = ""
foreach ($p in $perms) {
    if ($t -notmatch "android.permission.$p`"") {
        $add += "    <uses-permission android:name=`"android.permission.$p`" />`n"
    }
}
if ($add) { $t = $t.Replace("<application", $add + "    <application") }

if ($t -notmatch 'SheSafe: open the SMS') {
    $q = @"
    <!-- SheSafe: open the SMS, phone and browser apps -->
    <queries>
        <intent><action android:name="android.intent.action.SENDTO" /><data android:scheme="sms" /></intent>
        <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="sms" /></intent>
        <intent><action android:name="android.intent.action.DIAL" /><data android:scheme="tel" /></intent>
        <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="tel" /></intent>
        <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="https" /></intent>
    </queries>
"@
    $t = $t.Replace("</manifest>", $q + "`n</manifest>")
}

$t = $t -replace 'android:label="[^"]*"', 'android:label="SheSafe"'
[IO.File]::WriteAllText($manifest, $t)
Write-Host "OK  AndroidManifest.xml" -ForegroundColor Green

$widgetTest = Join-Path $root "test\widget_test.dart"
if ((Test-Path $widgetTest) -and ((Get-Content $widgetTest -Raw) -match "MyApp")) {
    Remove-Item $widgetTest
    Write-Host "OK  test\widget_test.dart (exemple Flutter) supprime" -ForegroundColor Green
}

Write-Host "Termine. Etape suivante : flutterfire configure"
