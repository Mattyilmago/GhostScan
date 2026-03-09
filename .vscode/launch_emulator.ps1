$emulatorExe = "$env:USERPROFILE\AppData\Local\Android\Sdk\emulator\emulator.exe"
$avdName = "Pixel7_API34"
$adb = "$env:USERPROFILE\AppData\Local\Android\Sdk\platform-tools\adb.exe"

if (-not (Test-Path $emulatorExe)) {
    Write-Error "Emulator not found at: $emulatorExe"
    exit 1
}

# Check if emulator is already running and fully booted
$devices = & $adb devices 2>&1
if ($devices -match "emulator-5554\s+device") {
    $booted = & $adb -s emulator-5554 shell getprop sys.boot_completed 2>&1
    if ($booted -match "1") {
        Write-Host "Emulator already running and booted, skipping launch."
        exit 0
    }
}

# Kill any stale emulator processes (prevent "multiple emulators with same AVD" error)
Write-Host "Killing any stale emulator processes..."
Get-Process | Where-Object { $_.Name -like "*emulator*" -or $_.Name -like "*qemu*" } | Stop-Process -Force -ErrorAction SilentlyContinue

# Wait until all emulator processes are gone
$waited = 0
while ((Get-Process | Where-Object { $_.Name -like "*emulator*" -or $_.Name -like "*qemu*" }).Count -gt 0 -and $waited -lt 15) {
    Start-Sleep -Seconds 1
    $waited++
}
Start-Sleep -Seconds 1

# Remove AVD lock directory if present (it's a folder, not a file)
$lockPath = "$env:USERPROFILE\.android\avd\$avdName.avd\hardware-qemu.ini.lock"
if (Test-Path $lockPath) {
    Write-Host "Removing stale lock: $lockPath"
    Remove-Item $lockPath -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "Starting AVD: $avdName ..."
Start-Process -FilePath $emulatorExe -ArgumentList "-avd", $avdName, "-no-snapshot-load", "-no-metrics", "-gpu", "swiftshader_indirect" -WindowStyle Normal

# Reposition emulator window to be vertically centered on screen
Start-Job -ScriptBlock {
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WinAPI {
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int x, int y, int w, int h, bool repaint);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
    [DllImport("user32.dll")] public static extern IntPtr FindWindow(string cls, string title);
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
    # Wait up to 30 s for the emulator window to appear
    $proc = $null
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 1
        $proc = Get-Process -Name "qemu-system-x86_64" -ErrorAction SilentlyContinue |
                Where-Object { $_.MainWindowHandle -ne 0 } |
                Select-Object -First 1
        if ($proc) { break }
    }
    if (-not $proc) { return }

    $hwnd = $proc.MainWindowHandle
    $rect = New-Object WinAPI+RECT
    [WinAPI]::GetWindowRect($hwnd, [ref]$rect) | Out-Null
    $winW = $rect.Right  - $rect.Left
    $winH = $rect.Bottom - $rect.Top

    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    Add-Type -AssemblyName System.Windows.Forms
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $posX  = $screen.Right  - $winW - 20
    $posY  = [Math]::Max(0, ($screen.Height - $winH) / 2)
    [WinAPI]::MoveWindow($hwnd, $posX, $posY, $winW, $winH, $true) | Out-Null
} | Out-Null

Write-Host "Waiting for emulator to appear..."
$timeout = 300
$elapsed = 0

# Step 1: wait for emulator to appear in adb devices
do {
    Start-Sleep -Seconds 3
    $elapsed += 3
    $status = & $adb devices 2>&1
} while ($status -notmatch "emulator-5554" -and $elapsed -lt $timeout)

if ($elapsed -ge $timeout) {
    Write-Error "Emulator did not appear within $timeout seconds."
    exit 1
}

Write-Host "Emulator detected, waiting for Android to boot..."

# Step 2: wait for sys.boot_completed = 1
do {
    Start-Sleep -Seconds 4
    $elapsed += 4
    $booted = & $adb -s emulator-5554 shell getprop sys.boot_completed 2>&1
} while ($booted -notmatch "1" -and $elapsed -lt $timeout)

if ($elapsed -ge $timeout) {
    Write-Error "Android did not finish booting within $timeout seconds."
    exit 1
}

Write-Host "Emulator is ready."
exit 0
