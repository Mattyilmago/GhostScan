$adb = "$env:USERPROFILE\AppData\Local\Android\Sdk\platform-tools\adb.exe"
$ipFile = "$PSScriptRoot\.phone_ip"

if (-not (Test-Path $adb)) {
    Write-Error "ADB not found at: $adb"
    exit 1
}

# Cerca un telefono fisico connesso via USB (esclude emulatori)
$devices = & $adb devices 2>&1
$usbDevice = $devices |
    Select-String "^\S+" |
    ForEach-Object { $_.Matches[0].Value } |
    Where-Object { $_ -ne "List" -and $_ -notmatch "^emulator" -and $_ -notmatch "^\*" -and $_ -notmatch "^$" } |
    Select-Object -First 1

if ($usbDevice) {
    Write-Host "Telefono trovato via USB: $usbDevice"
    Write-Host "Abilitazione ADB over WiFi (porta 5555)..."
    & $adb -s $usbDevice tcpip 5555 | Out-Null
    Start-Sleep -Seconds 2

    # Recupera IP del telefono dalla rete WiFi (usa inet addr di wlan0)
    $ipRaw = & $adb -s $usbDevice shell "ip addr show wlan0 2>/dev/null" 2>&1
    $ip = ($ipRaw | Select-String 'inet (\d+\.\d+\.\d+\.\d+)' | ForEach-Object { $_.Matches[0].Groups[1].Value } | Select-Object -First 1)

    if (-not $ip) {
        # Fallback: leggi src dall'ip route
        $ipRaw2 = & $adb -s $usbDevice shell "ip route show dev wlan0 2>/dev/null" 2>&1
        $ip = ($ipRaw2 | Select-String 'src (\d+\.\d+\.\d+\.\d+)' | ForEach-Object { $_.Matches[0].Groups[1].Value } | Select-Object -First 1)
    }

    if (-not $ip) {
        Write-Error "Impossibile ricavare l'IP del telefono. Assicurati che sia connesso al WiFi."
        exit 1
    }

    Write-Host "IP telefono: $ip"
    $ip | Set-Content $ipFile -Encoding UTF8
    Write-Host "IP salvato in $ipFile"

    Write-Host "Connessione ADB WiFi a $ip:5555 ..."
    $result = & $adb connect "${ip}:5555" 2>&1
    Write-Host $result

    if ($result -match "connected") {
        Write-Host "OK! D'ora in poi puoi scollegare il cavo."
        exit 0
    } else {
        Write-Error "Connessione WiFi fallita: $result"
        exit 1
    }
}

# Nessun USB: leggi IP salvato e riconnetti via WiFi
if (Test-Path $ipFile) {
    $ip = (Get-Content $ipFile -Encoding UTF8).Trim()
    Write-Host "Nessun USB trovato. Riconnessione WiFi a $ip:5555 ..."
    $result = & $adb connect "${ip}:5555" 2>&1
    Write-Host $result

    if ($result -match "connected|already connected") {
        Write-Host "Connesso via WiFi."
        exit 0
    } else {
        Write-Error "Connessione WiFi fallita. Prova a ricollegare il cavo una volta per re-abilitare ADB WiFi."
        exit 1
    }
} else {
    Write-Error "Nessun telefono via USB trovato e nessun IP salvato. Collega il telefono via cavo la prima volta."
    exit 1
}
