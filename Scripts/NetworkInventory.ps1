# ==========================================
# Network Inventory Script
# GaryTech Migration Toolkit
# ==========================================


# Load migration configuration

. "$PSScriptRoot\..\Config\Config.ps1"


# Check migration job exists

if (-not $Global:MigrationJob) {
    Write-Error "Migration job not defined. Run Start-Migration.ps1 first."
    exit
}


# Reports folder

$ReportFolder = Join-Path $Global:MigrationJob "Reports"


if (!(Test-Path $ReportFolder)) {
    New-Item -Path $ReportFolder -ItemType Directory -Force | Out-Null
}


# Report filename

$ComputerName = $env:COMPUTERNAME

$Date = Get-Date -Format "yyyy-MM-dd_HHmm"

$ReportPath = "$ReportFolder\Network_${ComputerName}_$Date.csv"


Write-Host "Collecting network configuration..." -ForegroundColor Cyan


# Get network adapters

$Adapters = Get-NetIPConfiguration |
Where-Object {
    $_.IPv4Address -ne $null -and
    $_.InterfaceAlias -notmatch "VMware|Bluetooth|Virtual|Hyper-V"
}



$Report = foreach ($Adapter in $Adapters) {

    [PSCustomObject]@{

        ComputerName   = $ComputerName

        Adapter        = $Adapter.InterfaceAlias

        IPv4Address    = $Adapter.IPv4Address.IPAddress

        PrefixLength   = $Adapter.IPv4Address.PrefixLength


        DefaultGateway = if ($Adapter.IPv4DefaultGateway) {
            $Adapter.IPv4DefaultGateway.NextHop
        }
        else {
            ""
        }


        DNSServers     = (
            $Adapter.DNSServer.ServerAddresses |
            Where-Object { $_ -notmatch "^fe80" } |
            Where-Object { $_ -notmatch ":" }
        ) -join ", "


        MACAddress     = (
            Get-NetAdapter -InterfaceIndex $Adapter.InterfaceIndex
        ).MacAddress


        DHCPEnabled    = (
            Get-NetIPInterface `
                -InterfaceIndex $Adapter.InterfaceIndex `
                -AddressFamily IPv4
        ).Dhcp

    }

}



# Export CSV

$Report | Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8



Write-Host ""

Write-Host "Network inventory complete." -ForegroundColor Green

Write-Host $ReportPath -ForegroundColor Yellow