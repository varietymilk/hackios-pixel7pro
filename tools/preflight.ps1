param(
    [string]$Adb = "adb",
    [string]$Fastboot = "fastboot"
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot

function Require-Command {
    param([string]$Name)
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        Write-Error "$Name is not on PATH"
    }
}

Require-Command $Adb
Require-Command $Fastboot

$adbDevices = & $Adb devices -l
Write-Host "ADB devices:"
Write-Host ($adbDevices -join "`n")

$serial = $null
foreach ($line in $adbDevices) {
    if ($line -match '^(\S+)\s+device\s') {
        $serial = $Matches[1]
        break
    }
}

if (-not $serial) {
    Write-Error "No phone in Android (device) state was found."
}

$device = (& $Adb -s $serial shell getprop ro.product.device).Trim()
$model = (& $Adb -s $serial shell getprop ro.product.model).Trim()
$vbmeta = (& $Adb -s $serial shell getprop ro.boot.vbmeta.device_state).Trim()
$rooted = (& $Adb -s $serial shell su -c "id" 2>$null)

Write-Host "Model: $model"
Write-Host "Device codename: $device"
Write-Host "VBMeta state: $vbmeta"

if ($device -ne "cheetah") {
    Write-Error "This build is for the Pixel 7 Pro codenamed cheetah; found '$device'."
}
if (-not $rooted -or $rooted -notmatch "uid=0") {
    Write-Warning "Magisk/root access was not detected; the README requires rooted access."
}

$required = @(
    "downloads/gpu/mali_csffw-r54p3.bin",
    "downloads/wifi/fw/fw_bcmdhd.bin",
    "downloads/wifi/fw/bcmdhd.cal",
    "downloads/wifi/fw/bcmdhd_clm.blob"
)

Write-Host "`nRequired local files:"
$missing = @()
foreach ($relative in $required) {
    $path = Join-Path $repo $relative
    if (Test-Path $path) {
        Write-Host "[present] $relative"
    } else {
        Write-Host "[missing] $relative"
        $missing += $relative
    }
}

if ($missing.Count -gt 0) {
    Write-Warning "Missing $($missing.Count) required vendor files. Do not commit or publish these files."
}

$fastbootDevices = & $Fastboot devices
Write-Host "`nFastboot devices:"
Write-Host ($fastbootDevices -join "`n")

Write-Host "`nPreflight complete. This script does not flash or boot anything."
