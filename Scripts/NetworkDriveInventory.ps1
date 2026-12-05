# ==========================================
# Network Drive Inventory Script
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

    New-Item `
        -Path $ReportFolder `
        -ItemType Directory `
        -Force | Out-Null

}


# Report filename

$ComputerName = $env:COMPUTERNAME

$Date = Get-Date -Format "yyyy-MM-dd_HHmm"

$ReportPath = "$ReportFolder\NetworkDrives_${ComputerName}_$Date.csv"


Write-Host "Collecting mapped drives..." -ForegroundColor Cyan


$Results = @()


# --------------------------------------------------
# Method 1 - Current user's mapped drives
# --------------------------------------------------

$NetworkKey = "HKCU:\Network"


if (Test-Path $NetworkKey) {

    Get-ChildItem $NetworkKey -ErrorAction SilentlyContinue | ForEach-Object {

        $DriveLetter = $_.PSChildName

        $Properties = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue

        if ($Properties.RemotePath) {

            $Results += [PSCustomObject]@{

                ComputerName = $ComputerName

                DriveLetter = "$DriveLetter`:"

                NetworkPath = $Properties.RemotePath

                Status = "Persistent mapped drive"

            }

        }

    }

}


# --------------------------------------------------
# Method 2 - Drives visible in the current session
# --------------------------------------------------

$LogicalDrives = Get-CimInstance Win32_LogicalDisk `
    -Filter "DriveType = 4" `
    -ErrorAction SilentlyContinue


foreach ($Drive in $LogicalDrives) {

    if ($Drive.DeviceID -and $Drive.ProviderName) {

        $AlreadyFound = $Results | Where-Object {

            $_.DriveLetter -eq $Drive.DeviceID

        }


        if (-not $AlreadyFound) {

            $Results += [PSCustomObject]@{

                ComputerName = $ComputerName

                DriveLetter = $Drive.DeviceID

                NetworkPath = $Drive.ProviderName

                Status = "Mapped drive"

            }

        }

    }

}


# --------------------------------------------------
# No drives found
# --------------------------------------------------

if ($Results.Count -eq 0) {

    $Results = [PSCustomObject]@{

        ComputerName = $ComputerName

        DriveLetter = ""

        NetworkPath = ""

        Status = "No mapped drives found"

    }

}


# --------------------------------------------------
# Export CSV
# --------------------------------------------------

$Results |
Export-Csv `
    $ReportPath `
    -NoTypeInformation `
    -Encoding UTF8


Write-Host ""

Write-Host "Mapped drive inventory complete" -ForegroundColor Green

Write-Host ""

$Results | Format-Table -AutoSize

Write-Host ""

Write-Host "Report:" -ForegroundColor Yellow

Write-Host $ReportPath