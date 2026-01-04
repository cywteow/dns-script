# -----------------------------
# Admin privilege check
# -----------------------------
$IsAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $IsAdmin) {
    Write-Error "This script must be run as Administrator."
    exit 1
}

# -----------------------------
# Adapter exclusion patterns
# -----------------------------
$excludePattern = 'VPN|Virtual|Hyper-V|VMware|VirtualBox|TAP|TUN|WireGuard|WSL|Loopback'

# -----------------------------
# Get active physical adapters
# -----------------------------
$activeAdapters = Get-NetAdapter | Where-Object {
    $_.Status -eq 'Up' -and
    $_.HardwareInterface -eq $true -and
    $_.InterfaceDescription -notmatch $excludePattern
}

if (-not $activeAdapters) {
    Write-Warning "No eligible active network adapters found."
    exit 0
}

# -----------------------------
# Apply Google DNS
# -----------------------------
foreach ($adapter in $activeAdapters) {
    try {
        Write-Host "Updating DNS for adapter: $($adapter.Name)" -ForegroundColor Cyan

        Set-DnsClientServerAddress `
            -InterfaceIndex $adapter.InterfaceIndex `
            -ServerAddresses "8.8.8.8", "8.8.4.4"

        Write-Host "  ✔ Google DNS applied" -ForegroundColor Green
    }
    catch {
        Write-Warning "  ✖ Failed to update DNS for $($adapter.Name): $_"
    }
}

Write-Host "DNS update completed." -ForegroundColor Yellow
