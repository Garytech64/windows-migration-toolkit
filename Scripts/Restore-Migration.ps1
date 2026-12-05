# ==========================================
# Restore Migration Script
# GaryTech Migration Toolkit
# ==========================================

Clear-Host

Write-Host "====================================="
Write-Host " GaryTech Migration Restore"
Write-Host "====================================="
Write-Host ""


# --------------------------------------------------
# Load migration configuration
# --------------------------------------------------

. "$PSScriptRoot\..\Config\Config.ps1"


# --------------------------------------------------
# Load current migration job
# --------------------------------------------------

if (-not $Global:MigrationJob) {

    $CurrentJobFile = Join-Path $Paths.Root "CurrentJob.txt"

    if (Test-Path $CurrentJobFile) {

        $JobReference = (Get-Content $CurrentJobFile -Raw).Trim()

if ([System.IO.Path]::IsPathRooted($JobReference)) {
    $Global:MigrationJob = $JobReference
}
else {
    $Global:MigrationJob = Join-Path $Paths.Root $JobReference
}

    }
    else {

        Write-Error "Current migration job not found. Run Start-Migration.ps1 first."

        exit

    }

}


# --------------------------------------------------
# Paths
# --------------------------------------------------

$MigrationStore = Join-Path $Global:MigrationJob "MigrationStore"

$LogFolder = Join-Path $Global:MigrationJob "Logs"


if (!(Test-Path $MigrationStore)) {

    Write-Error "MigrationStore not found:"
    Write-Error $MigrationStore

    exit

}


if (!(Test-Path $LogFolder)) {

    New-Item `
        -Path $LogFolder `
        -ItemType Directory `
        -Force | Out-Null

}


# --------------------------------------------------
# Discover captured users
# --------------------------------------------------

$Users = @(
    Get-ChildItem $MigrationStore -Directory |
    Sort-Object Name
)


if ($Users.Count -eq 0) {

    Write-Error "No captured users found."

    exit

}


# --------------------------------------------------
# User selection
# --------------------------------------------------

Write-Host ""
Write-Host "====================================="
Write-Host " Users Found"
Write-Host "====================================="
Write-Host ""

for ($i = 0; $i -lt $Users.Count; $i++) {

    Write-Host "$($i + 1). $($Users[$i].Name)"

}

Write-Host ""

$Selection = Read-Host "Select user"


if ($Selection -notmatch '^\d+$') {

    Write-Error "Invalid user selection."

    exit

}


$Index = [int]$Selection - 1


if ($Index -lt 0 -or $Index -ge $Users.Count) {

    Write-Error "Invalid user selection."

    exit

}


$SelectedUser = $Users[$Index].Name


Write-Host ""
Write-Host "Selected user:" -ForegroundColor Cyan
Write-Host $SelectedUser
Write-Host ""


# --------------------------------------------------
# Destination profile
# --------------------------------------------------

$DestinationProfile = "C:\Users\$SelectedUser"


Write-Host "Checking destination profile..." -ForegroundColor Yellow


if (!(Test-Path $DestinationProfile)) {

    Write-Host ""
    Write-Host "ERROR:" -ForegroundColor Red
    Write-Host "$DestinationProfile not found."
    Write-Host ""
    Write-Host "Log in once as the user before running restore."
    Write-Host ""

    exit

}


Write-Host "Profile found:" -ForegroundColor Green
Write-Host $DestinationProfile
Write-Host ""


# --------------------------------------------------
# Available restore folders
# --------------------------------------------------

$RestoreFolders = @(
    "Desktop",
    "Documents",
    "Downloads",
    "Pictures",
    "Favorites",
    ".ssh",
    "AppData\Local\Google\Chrome\User Data",
    "AppData\Local\Microsoft\Edge\User Data",
    "AppData\Local\Microsoft\Credentials",
    "AppData\Roaming"
)


# --------------------------------------------------
# Find folders actually captured
# --------------------------------------------------

$AvailableFolders = @()

foreach ($Folder in $RestoreFolders) {

    $Source = Join-Path `
        $MigrationStore `
        "$SelectedUser\$Folder"

    if (Test-Path $Source) {

        $AvailableFolders += $Folder

    }

}


if ($AvailableFolders.Count -eq 0) {

    Write-Error "No recognised restore data was found for $SelectedUser."

    exit

}


# --------------------------------------------------
# Display restore menu
# --------------------------------------------------

Write-Host ""
Write-Host "====================================="
Write-Host " Available Restore Data"
Write-Host "====================================="
Write-Host ""

for ($i = 0; $i -lt $AvailableFolders.Count; $i++) {

    Write-Host "$($i + 1). $($AvailableFolders[$i])"

}

Write-Host ""
Write-Host "A. Restore ALL"
Write-Host "Q. Quit"
Write-Host ""

$RestoreSelection = Read-Host "Enter selection (e.g. 1,3,5)"


# --------------------------------------------------
# Quit
# --------------------------------------------------

if ($RestoreSelection.Trim().ToUpper() -eq "Q") {

    Write-Host ""
    Write-Host "Restore cancelled." -ForegroundColor Yellow
    exit

}


# --------------------------------------------------
# Restore ALL
# --------------------------------------------------

if ($RestoreSelection.Trim().ToUpper() -eq "A") {

    $SelectedFolders = @($AvailableFolders)

}
else {

    # --------------------------------------------------
    # Parse multiple selections
    # --------------------------------------------------

    $SelectedNumbers = $RestoreSelection -split ',' |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -match '^\d+$' }


    if ($SelectedNumbers.Count -eq 0) {

        Write-Host ""
        Write-Host "No valid selections entered." -ForegroundColor Red
        exit

    }


    $SelectedFolders = @()


    foreach ($Number in $SelectedNumbers) {

        $FolderIndex = [int]$Number - 1


        if ($FolderIndex -ge 0 -and $FolderIndex -lt $AvailableFolders.Count) {

            $FolderName = $AvailableFolders[$FolderIndex]


            if ($SelectedFolders -notcontains $FolderName) {

                $SelectedFolders += $FolderName

            }

        }
        else {

            Write-Host ""
            Write-Host "Invalid selection: $Number" -ForegroundColor Red
            exit

        }

    }

}


# --------------------------------------------------
# Show selected folders
# --------------------------------------------------

Write-Host ""
Write-Host "====================================="
Write-Host " Restore Selection"
Write-Host "====================================="
Write-Host ""

Write-Host "User:" -ForegroundColor Cyan
Write-Host $SelectedUser

Write-Host ""

Write-Host "Destination:" -ForegroundColor Cyan
Write-Host $DestinationProfile

Write-Host ""

Write-Host "Folders to restore:" -ForegroundColor Cyan

foreach ($Folder in $SelectedFolders) {

    Write-Host " - $Folder"

}

Write-Host ""


# --------------------------------------------------
# Confirmation
# --------------------------------------------------

$Confirmation = Read-Host "Proceed with restore? (Y/N)"


if ($Confirmation.Trim().ToUpper() -ne "Y") {

    Write-Host ""
    Write-Host "Restore cancelled." -ForegroundColor Yellow
    exit

}


# --------------------------------------------------
# Close browsers
# --------------------------------------------------

Write-Host ""
Write-Host "Closing browsers..." -ForegroundColor Yellow


Get-Process chrome -ErrorAction SilentlyContinue |
Stop-Process -Force


Get-Process msedge -ErrorAction SilentlyContinue |
Stop-Process -Force


Start-Sleep -Seconds 3


# --------------------------------------------------
# Logging
# --------------------------------------------------

$ComputerName = $env:COMPUTERNAME

$Date = Get-Date -Format "yyyy-MM-dd_HHmmss"

$LogPath = "$LogFolder\Restore_$ComputerName`_$Date.csv"

$Results = @()


# --------------------------------------------------
# Restore selected folders
# --------------------------------------------------

foreach ($Folder in $SelectedFolders) {

    $Source = Join-Path `
        $MigrationStore `
        "$SelectedUser\$Folder"


    $Destination = Join-Path `
        $DestinationProfile `
        $Folder


    Write-Host ""
    Write-Host "====================================="
    Write-Host " Restoring: $Folder"
    Write-Host "====================================="
    Write-Host ""


    if (!(Test-Path $Source)) {

        Write-Host "Source not found - skipped." -ForegroundColor Yellow

        $Results += [PSCustomObject]@{

            Date        = $Date
            Computer    = $ComputerName
            User        = $SelectedUser
            Folder      = $Folder
            Source      = $Source
            Destination = $Destination
            Status      = "Source not found"

        }

        continue

    }


    if (!(Test-Path $Destination)) {

        New-Item `
            -Path $Destination `
            -ItemType Directory `
            -Force | Out-Null

    }


    robocopy `
        $Source `
        $Destination `
        /E `
        /COPY:DAT `
        /R:2 `
        /W:2 `
        /XJ `
        /NFL `
        /NDL


    $RoboCopyExitCode = $LASTEXITCODE


    if ($RoboCopyExitCode -lt 8) {

        $Status = "Success"

    }
    else {

        $Status = "Failed"

    }


    $Results += [PSCustomObject]@{

        Date        = $Date
        Computer    = $ComputerName
        User        = $SelectedUser
        Folder      = $Folder
        Source      = $Source
        Destination = $Destination
        Status      = $Status
        RobocopyCode = $RoboCopyExitCode

    }


    if ($Status -eq "Success") {

        Write-Host ""
        Write-Host "$Folder restored successfully." -ForegroundColor Green

    }
    else {

        Write-Host ""
        Write-Host "$Folder restore FAILED." -ForegroundColor Red

    }

}


# --------------------------------------------------
# Write log
# --------------------------------------------------

$Results |
Export-Csv `
    $LogPath `
    -NoTypeInformation `
    -Encoding UTF8


# --------------------------------------------------
# Summary
# --------------------------------------------------

$Success = @(
    $Results |
    Where-Object { $_.Status -eq "Success" }
).Count


$Failed = @(
    $Results |
    Where-Object { $_.Status -eq "Failed" }
).Count


$Skipped = @(
    $Results |
    Where-Object { $_.Status -eq "Source not found" }
).Count


Write-Host ""
Write-Host "====================================="
Write-Host " Migration Restore Complete"
Write-Host "====================================="
Write-Host ""

Write-Host "User:"
Write-Host $SelectedUser -ForegroundColor Cyan

Write-Host ""

Write-Host "Successful:"
Write-Host $Success -ForegroundColor Green

Write-Host ""

Write-Host "Failed:"
Write-Host $Failed -ForegroundColor Red

Write-Host ""

Write-Host "Skipped:"
Write-Host $Skipped -ForegroundColor Yellow

Write-Host ""

Write-Host "Log:"
Write-Host $LogPath -ForegroundColor Yellow

Write-Host ""