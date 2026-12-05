# Hardware Inventory Script
# PC Migration Toolkit

# Load migration configuration

. "$PSScriptRoot\..\Config\Config.ps1"


# Check that Start-Migration created a job

if (-not $Global:MigrationJob) {
    Write-Error "Migration job not defined. Run Start-Migration.ps1 first."
    exit
}


# Reports go into current job folder

$ReportFolder = Join-Path $Global:MigrationJob "Reports"


if (!(Test-Path $ReportFolder)) {
    New-Item -Path $ReportFolder -ItemType Directory -Force | Out-Null
}

$ComputerName = $env:COMPUTERNAME
$Date = Get-Date -Format "yyyy-MM-dd_HHmm"

$ReportPath = "$ReportFolder\Hardware_${ComputerName}_$Date.csv"

Write-Host "Collecting hardware information..." -ForegroundColor Cyan

$Computer = Get-CimInstance Win32_ComputerSystem
$BIOS = Get-CimInstance Win32_BIOS
$OS = Get-CimInstance Win32_OperatingSystem
$CPU = Get-CimInstance Win32_Processor
$Memory = Get-CimInstance Win32_PhysicalMemory

$Report = [PSCustomObject]@{

    ComputerName   = $ComputerName

    Manufacturer   = $Computer.Manufacturer

    Model          = $Computer.Model

    SerialNumber   = $BIOS.SerialNumber

    BIOSVersion    = $BIOS.SMBIOSBIOSVersion

    WindowsVersion = $OS.Caption

    WindowsBuild   = $OS.BuildNumber

    CPU            = ($CPU.Name -join ", ")

    RAM_GB         = [math]::Round(($Memory.Capacity | Measure-Object -Sum).Sum / 1GB, 2)

}

$Report | Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8

Write-Host ""
Write-Host "Hardware inventory complete" -ForegroundColor Green
Write-Host $ReportPath