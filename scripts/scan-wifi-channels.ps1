<#
.SYNOPSIS
    Scans nearby 2.4GHz and 5GHz Wi-Fi access points to detect channel congestion
    and recommend the cleanest non-overlapping channels.
    Uses native Windows `netsh wlan show networks mode=bssid`, and falls back to
    an attached Android phone via `adb` if the desktop PC has no Wi-Fi adapter.
#>

Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "   WI-FI SPECTRUM & CHANNEL CONGESTION SCANNER" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan

$ch24 = @{ 1 = 0; 2 = 0; 3 = 0; 4 = 0; 5 = 0; 6 = 0; 7 = 0; 8 = 0; 9 = 0; 10 = 0; 11 = 0; 12 = 0; 13 = 0 }
$ch5  = @{}
$foundNetworks = 0
$sourceUsed = "None"

# 1. Try native Windows Wi-Fi interface first
$wlanOut = (netsh wlan show networks mode=bssid 2>$null) | Out-String
if ($wlanOut -match 'Channel\s*:\s*(\d+)') {
    $sourceUsed = "Windows Wireless Adapter (netsh wlan)"
    $lines = $wlanOut -split "`r?`n"
    foreach ($line in $lines) {
        if ($line -match 'Channel\s*:\s*(\d+)') {
            $ch = [int]$matches[1]
            $foundNetworks++
            if ($ch -ge 1 -and $ch -le 13) {
                $ch24[$ch] = $ch24[$ch] + 1
            } elseif ($ch -ge 36) {
                if (-not $ch5.ContainsKey($ch)) { $ch5[$ch] = 0 }
                $ch5[$ch] = $ch5[$ch] + 1
            }
        }
    }
}

# 2. Fallback: Check if an Android phone is connected via ADB (useful for Ethernet-only desktops)
if ($foundNetworks -eq 0 -and (Get-Command adb -ErrorAction SilentlyContinue)) {
    $adbDevices = (adb devices 2>$null) | Out-String
    if ($adbDevices -match "\tdevice") {
        Write-Host "[INFO] No active Windows Wi-Fi adapter found. Scanning via connected Android device (ADB)..." -ForegroundColor Yellow
        $adbScan = (adb shell cmd wifi list-scan-results 2>$null) | Out-String
        if ($adbScan) {
            $sourceUsed = "Android Device via ADB (cmd wifi list-scan-results)"
            foreach ($line in ($adbScan -split "`r?`n")) {
                if ($line -match '\s(24\d\d|5\d\d\d)\s') {
                    $freq = [int]$matches[1]
                    $foundNetworks++
                    if ($freq -ge 2412 -and $freq -le 2472) {
                        $ch = [int](($freq - 2407) / 5)
                        if ($ch24.ContainsKey($ch)) { $ch24[$ch] = $ch24[$ch] + 1 }
                    } elseif ($freq -ge 5180 -and $freq -le 5885) {
                        $ch = [int](($freq - 5000) / 5)
                        if (-not $ch5.ContainsKey($ch)) { $ch5[$ch] = 0 }
                        $ch5[$ch] = $ch5[$ch] + 1
                    }
                }
            }
        }
    }
}

if ($foundNetworks -eq 0) {
    Write-Host "[INFO] No Wi-Fi adapter active on this PC and no Android phone detected via ADB." -ForegroundColor Yellow
    Write-Host "       To scan your home Wi-Fi spectrum from an Ethernet-only desktop:" -ForegroundColor Gray
    Write-Host "       1. Connect an Android phone with USB Debugging enabled (adb), OR" -ForegroundColor Gray
    Write-Host "       2. Run this script on a Windows laptop connected to Wi-Fi." -ForegroundColor Gray
    exit 0
}

Write-Host "Scan Source : $sourceUsed" -ForegroundColor Green
Write-Host "Total BSSIDs: $foundNetworks detected`n" -ForegroundColor Green

# Evaluate 2.4GHz non-overlapping channels (1, 6, 11) including adjacent channel overlap penalty
Write-Host "--- 2.4GHz Band Congestion (Channels 1, 6, 11) ---" -ForegroundColor Cyan
$scores24 = @{}
foreach ($target in @(1, 6, 11)) {
    $direct = $ch24[$target]
    $overlap = 0
    foreach ($c in 1..13) {
        if ($c -ne $target -and [math]::Abs($c - $target) -le 2) {
            $overlap += $ch24[$c]
        }
    }
    $scores24[$target] = $direct + $overlap
    Write-Host ("  Channel {0,2} : {1} direct APs | {2} adjacent overlapping APs (Total Interference Score: {3})" -f $target, $direct, $overlap, $scores24[$target])
}
$best24 = ($scores24.GetEnumerator() | Sort-Object Value | Select-Object -First 1).Key
Write-Host "  -> Recommended 2.4GHz Channel: Channel $best24 (lowest interference)`n" -ForegroundColor Green

# Evaluate 5GHz channels
Write-Host "--- 5GHz Band Usage ---" -ForegroundColor Cyan
if ($ch5.Count -gt 0) {
    $ch5.GetEnumerator() | Sort-Object Key | ForEach-Object {
        Write-Host ("  Channel {0,3} : {1} APs" -f $_.Key, $_.Value)
    }
    $preferred5 = @(36, 40, 44, 48, 149, 153, 157, 161)
    $best5 = $preferred5 | Sort-Object { if ($ch5.ContainsKey($_)) { $ch5[$_] } else { 0 } } | Select-Object -First 1
    Write-Host "  -> Recommended 5GHz Primary Channel: Channel $best5 (36-48 or 149-161 non-DFS)" -ForegroundColor Green
} else {
    Write-Host "  No 5GHz APs detected. Channel 36 or 149 (160MHz width) is clear." -ForegroundColor Green
}
Write-Host "`n[TIP] Before changing your router's 2.4GHz channel, check connected IoT devices so smart speakers/cameras reconnect smoothly." -ForegroundColor Gray
