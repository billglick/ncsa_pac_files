#requires -Version 5.1
#
# reload_pac_windows.ps1 - force Windows to reload its proxy auto-config
# (PAC) settings for the current user.
#
# The AutoConfigURL registry value is bounced (removed and re-created)
# and WinINet is then told that the settings changed, which makes Windows
# and applications that follow the system proxy re-fetch the .pac file.
# Useful after the PAC file served to this machine changes.
#
# Usage (no admin rights required):
#   powershell -ExecutionPolicy Bypass -File scripts\reload_pac_windows.ps1
#   pwsh -File scripts/reload_pac_windows.ps1        # PowerShell 7+

$ErrorActionPreference = 'Stop'

# Refuse to run on non-Windows platforms. PowerShell 7 defines $IsWindows;
# Windows PowerShell 5.1 does not (and only runs on Windows anyway).
if (Get-Variable -Name IsWindows -ErrorAction SilentlyContinue) {
    if (-not $IsWindows) {
        Write-Error 'This script only works on Windows.'
        exit 1
    }
}

$internetSettings = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'

$pacUrl = (Get-ItemProperty -Path $internetSettings -Name AutoConfigURL -ErrorAction SilentlyContinue).AutoConfigURL
if (-not $pacUrl) {
    Write-Output 'No automatic proxy (PAC) URL is configured for this user.'
    exit 0
}

Write-Output "Reloading PAC for: $pacUrl"

# Bounce the value so Windows treats it as a settings change and
# re-fetches the .pac file. Restore it if anything goes wrong so the
# user is never left without a PAC URL.
Remove-ItemProperty -Path $internetSettings -Name AutoConfigURL
try {
    Start-Sleep -Seconds 2
    New-ItemProperty -Path $internetSettings -Name AutoConfigURL -Value $pacUrl -PropertyType String -Force | Out-Null
} catch {
    New-ItemProperty -Path $internetSettings -Name AutoConfigURL -Value $pacUrl -PropertyType String -Force | Out-Null
    throw
}

# Tell WinINet consumers (browsers, apps using the system proxy) that the
# proxy settings changed and they should re-read them.
if (-not ('NcsaPac.WinINet' -as [type])) {
    Add-Type -Namespace NcsaPac -Name WinINet -MemberDefinition @'
[DllImport("wininet.dll", SetLastError = true)]
public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int lpdwBufferLength);
'@
}

$INTERNET_OPTION_SETTINGS_CHANGED = 39
$INTERNET_OPTION_REFRESH = 37

$notified = [NcsaPac.WinINet]::InternetSetOption([IntPtr]::Zero, $INTERNET_OPTION_SETTINGS_CHANGED, [IntPtr]::Zero, 0)
$refreshed = [NcsaPac.WinINet]::InternetSetOption([IntPtr]::Zero, $INTERNET_OPTION_REFRESH, [IntPtr]::Zero, 0)
if (-not ($notified -and $refreshed)) {
    Write-Warning 'Could not notify WinINet of the change; some applications may need a restart to pick up the new PAC file.'
}

Write-Output "Reloaded PAC: $pacUrl"
