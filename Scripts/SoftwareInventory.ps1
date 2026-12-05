# ==========================================
# Software Inventory Script
# GaryTech Migration Toolkit
# ==========================================


# Load migration configuration

. "$PSScriptRoot\..\Config\Config.ps1"


# Check migration job exists

if (-not $Global:MigrationJob) {
    Write-Error "Migration job not defined. Run Start-Migration.ps1 first."
    exit
}


# Reports folder for current PC job

$ReportFolder = Join-Path $Global:MigrationJob "Reports"


if (!(Test-Path $ReportFolder)) {
    New-Item -Path $ReportFolder -ItemType Directory -Force | Out-Null
}


# Create report filename

$ComputerName = $env:COMPUTERNAME

$Date = Get-Date -Format "yyyy-MM-dd_HHmm"

$ReportPath = "$ReportFolder\InstalledSoftware_${ComputerName}_$Date.csv"


Write-Host "Collecting installed software..." -ForegroundColor Cyan


# Collect software

$Apps = @()


# 64-bit applications

$Apps += Get-ItemProperty `
    HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\* `
    -ErrorAction SilentlyContinue


# 32-bit applications

$Apps += Get-ItemProperty `
    HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* `
    -ErrorAction SilentlyContinue



# Process and export

$Apps |
Select-Object DisplayName, DisplayVersion, Publisher, InstallDate |
Where-Object { $_.DisplayName } |
Sort-Object DisplayName |
Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8



Write-Host ""

Write-Host "Software inventory complete" -ForegroundColor Green

Write-Host "Report saved to:"

Write-Host $ReportPath -ForegroundColor Yellow