# ==========================================
# Disk Inventory Script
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

$ReportPath = "$ReportFolder\Disks_${ComputerName}_$Date.csv"


Write-Host "Collecting disk information..." -ForegroundColor Cyan


# Collect disk information

$Disks = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" |
Select-Object `
    DeviceID,
VolumeName,
FileSystem,
@{Name = "Size_GB"; Expression = { [math]::Round($_.Size / 1GB, 2) } },
@{Name = "Free_GB"; Expression = { [math]::Round($_.FreeSpace / 1GB, 2) } },
@{Name = "Free_Percent"; Expression = {
        if ($_.Size -gt 0) {
            [math]::Round(($_.FreeSpace / $_.Size) * 100, 2)
        }
        else {
            0
        }
    }
}


# Export

$Disks | Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8


Write-Host ""

Write-Host "Disk inventory complete." -ForegroundColor Green

Write-Host "Report saved to:" -ForegroundColor White

Write-Host $ReportPath -ForegroundColor Yellow