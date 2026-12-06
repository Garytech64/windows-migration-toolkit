
# ==========================================
# MSP PC Replacement Toolkit
# Capture-Migration.ps1
# ==========================================

Clear-Host

Write-Host "====================================="
Write-Host " MSP PC Migration Capture"
Write-Host "====================================="
Write-Host ""


# --------------------------------------------------
# Load configuration
# --------------------------------------------------

. "$PSScriptRoot\..\Config\Config.ps1"


# --------------------------------------------------
# Load current migration job
#
# CurrentJob.txt may contain either:
#   Jobs\Customer\Computer
#
# or an older absolute path such as:
#   E:\Migration\Jobs\Customer\Computer
#
# Both are supported.
# --------------------------------------------------

if (-not $Global:MigrationJob) {

    $CurrentJobFile = Join-Path $Paths.Root "CurrentJob.txt"

    if (!(Test-Path $CurrentJobFile)) {

        Write-Error "CurrentJob.txt not found:"
        Write-Host $CurrentJobFile

        exit 1

    }


    $JobReference = (Get-Content $CurrentJobFile -Raw).Trim()


    if ([string]::IsNullOrWhiteSpace($JobReference)) {

        Write-Error "CurrentJob.txt is empty."

        exit 1

    }


    # Resolve relative or absolute job path

    if ([System.IO.Path]::IsPathRooted($JobReference)) {

        $Global:MigrationJob = $JobReference

    }
    else {

        $Global:MigrationJob = Join-Path $Paths.Root $JobReference

    }

}


# --------------------------------------------------
# Verify migration job
# --------------------------------------------------

if (!(Test-Path $Global:MigrationJob)) {

    Write-Error "Migration job not found:"
    Write-Host $Global:MigrationJob

    exit 1

}


Write-Host "Migration Job:"
Write-Host $Global:MigrationJob -ForegroundColor Cyan
Write-Host ""


# --------------------------------------------------
# Paths
# --------------------------------------------------

$MigrationStore = Join-Path $Global:MigrationJob "MigrationStore"

$LogFolder = Join-Path $Global:MigrationJob "Logs"

$SelectedUsersFile = Join-Path $Global:MigrationJob "SelectedUsers.txt"


# --------------------------------------------------
# Verify MigrationStore
# --------------------------------------------------

if (!(Test-Path $MigrationStore)) {

    Write-Error "MigrationStore not found:"
    Write-Host $MigrationStore

    exit 1

}


# --------------------------------------------------
# Verify selected users
# --------------------------------------------------

if (!(Test-Path $SelectedUsersFile)) {

    Write-Error "SelectedUsers.txt not found:"
    Write-Host $SelectedUsersFile

    exit 1

}


$SelectedUsers = @(
    Get-Content $SelectedUsersFile |
    Where-Object {
        -not [string]::IsNullOrWhiteSpace($_)
    }
)


if ($SelectedUsers.Count -eq 0) {

    Write-Error "No users are listed in SelectedUsers.txt."

    exit 1

}


# --------------------------------------------------
# Create log folder
# --------------------------------------------------

if (!(Test-Path $LogFolder)) {

    New-Item `
        -Path $LogFolder `
        -ItemType Directory `
        -Force | Out-Null

}


# --------------------------------------------------
# Display capture information
# --------------------------------------------------

Write-Host ""
Write-Host "====================================="
Write-Host " Users Selected For Capture"
Write-Host "====================================="
Write-Host ""

foreach ($User in $SelectedUsers) {

    Write-Host " - $User"

}

Write-Host ""


# --------------------------------------------------
# Capture each selected user
# --------------------------------------------------

$ComputerName = $env:COMPUTERNAME

$Date = Get-Date -Format "yyyy-MM-dd_HHmmss"

$LogPath = Join-Path `
    $LogFolder `
    "Capture_$ComputerName`_$Date.csv"


$Results = @()


foreach ($User in $SelectedUsers) {

    $User = $User.Trim()

    if ([string]::IsNullOrWhiteSpace($User)) {

        continue

    }


    Write-Host ""
    Write-Host "====================================="
    Write-Host " Capturing: $User"
    Write-Host "====================================="
    Write-Host ""


    $UserSource = "C:\Users\$User"

    $UserDestination = Join-Path `
        $MigrationStore `
        $User


    # --------------------------------------------------
    # Verify source profile
    # --------------------------------------------------

    if (!(Test-Path $UserSource)) {

        Write-Host "Source profile not found:" -ForegroundColor Red
        Write-Host $UserSource

        $Results += [PSCustomObject]@{

            Date         = $Date
            Computer     = $ComputerName
            User         = $User
            Source       = $UserSource
            Destination  = $UserDestination
            Status       = "Source profile not found"
            RobocopyCode = $null

        }

        continue

    }


    # --------------------------------------------------
    # Create destination
    # --------------------------------------------------

    if (!(Test-Path $UserDestination)) {

        New-Item `
            -Path $UserDestination `
            -ItemType Directory `
            -Force | Out-Null

    }


    # --------------------------------------------------
    # Capture profile
    # --------------------------------------------------

    Write-Host "Source:"
    Write-Host $UserSource

    Write-Host ""

    Write-Host "Destination:"
    Write-Host $UserDestination

    Write-Host ""

    Write-Host "Capturing profile..." -ForegroundColor Yellow


    robocopy `
        $UserSource `
        $UserDestination `
        /E `
        /COPY:DAT `
        /R:2 `
        /W:2 `
        /XJ /XD WindowsApps /NFL /NDL /NP


    $RobocopyExitCode = $LASTEXITCODE


    # --------------------------------------------------
    # Determine result
    # --------------------------------------------------

    if ($RobocopyExitCode -lt 8) {

        $Status = "Success"

        Write-Host ""
        Write-Host "Capture completed successfully." -ForegroundColor Green

    }
    else {

        $Status = "Failed"

        Write-Host ""
        Write-Host "Capture FAILED." -ForegroundColor Red

    }


    # --------------------------------------------------
    # Record result
    # --------------------------------------------------

    $Results += [PSCustomObject]@{

        Date         = $Date
        Computer     = $ComputerName
        User         = $User
        Source       = $UserSource
        Destination  = $UserDestination
        Status       = $Status
        RobocopyCode = $RobocopyExitCode

    }

}


# --------------------------------------------------
# Write capture log
# --------------------------------------------------

$Results |
Export-Csv `
    -Path $LogPath `
    -NoTypeInformation `
    -Encoding UTF8


# --------------------------------------------------
# Summary
# --------------------------------------------------

$Success = @(
    $Results |
    Where-Object {
        $_.Status -eq "Success"
    }
).Count


$Failed = @(
    $Results |
    Where-Object {
        $_.Status -eq "Failed"
    }
).Count


$Missing = @(
    $Results |
    Where-Object {
        $_.Status -eq "Source profile not found"
    }
).Count


Write-Host ""
Write-Host "====================================="
Write-Host " Capture Complete"
Write-Host "====================================="
Write-Host ""

Write-Host "Computer:"
Write-Host $ComputerName -ForegroundColor Cyan

Write-Host ""

Write-Host "Migration Job:"
Write-Host $Global:MigrationJob -ForegroundColor Cyan

Write-Host ""

Write-Host "Successful:"
Write-Host $Success -ForegroundColor Green

Write-Host ""

Write-Host "Failed:"
Write-Host $Failed -ForegroundColor Red

Write-Host ""

Write-Host "Profiles not found:"
Write-Host $Missing -ForegroundColor Yellow

Write-Host ""

Write-Host "Log:"
Write-Host $LogPath -ForegroundColor Yellow

Write-Host ""

