```powershell
# ==========================================
# MSP PC Replacement Toolkit v1.1
# Start-Migration.ps1
# ==========================================

Clear-Host

Write-Host "====================================="
Write-Host " MSP PC Replacement Toolkit v1.1"
Write-Host "====================================="
Write-Host ""


# --------------------------------------------------
# Load configuration
# --------------------------------------------------

. "$PSScriptRoot\Config\Config.ps1"


# --------------------------------------------------
# Computer information
# --------------------------------------------------

$ComputerName = $env:COMPUTERNAME

Write-Host "Computer detected:"
Write-Host $ComputerName
Write-Host ""


# --------------------------------------------------
# Customer name
# --------------------------------------------------

$Customer = Read-Host "Enter Customer Name"

if ([string]::IsNullOrWhiteSpace($Customer)) {

    $Customer = "Unknown"

}


# --------------------------------------------------
# Create Job Folder
# --------------------------------------------------

$CustomerFolder = Join-Path $Paths.Jobs $Customer

$JobFolder = Join-Path $CustomerFolder $ComputerName


$Folders = @(
    "Reports",
    "Logs",
    "Backup",
    "Store",
    "Archive",
    "MigrationStore"
)


foreach ($Folder in $Folders) {

    New-Item `
        -ItemType Directory `
        -Path (Join-Path $JobFolder $Folder) `
        -Force | Out-Null

}


Write-Host ""
Write-Host "Job created:"
Write-Host $JobFolder
Write-Host ""


# --------------------------------------------------
# Save current migration job
#
# CurrentJob.txt stores a path relative to the
# toolkit root so the toolkit remains portable
# between drive letters.
# --------------------------------------------------

$CurrentJobFile = Join-Path $Paths.Root "CurrentJob.txt"

$RelativeJobPath = $JobFolder.Substring($Paths.Root.Length).TrimStart('\')

$RelativeJobPath | Set-Content `
    -Path $CurrentJobFile `
    -Encoding UTF8


Write-Host "Current job reference:"
Write-Host $RelativeJobPath -ForegroundColor Cyan
Write-Host ""


# --------------------------------------------------
# Set global migration job for this session
# --------------------------------------------------

$Global:MigrationJob = $JobFolder


# ==========================================
# Inventory
# ==========================================

Write-Host "Starting inventory..."
Write-Host ""


$Scripts = @(
    "HardwareInventory.ps1",
    "SoftwareInventory.ps1",
    "DiskInventory.ps1",
    "NetworkInventory.ps1",
    "NetworkDriveInventory.ps1",
    "printerInventory.ps1",
    "UserProfileInventory.ps1",
    "ProfileFolderAnalysis.ps1",
    "LargeFileInventory.ps1"
)


foreach ($Script in $Scripts) {

    Write-Host "Running $Script..."

    $ScriptPath = Join-Path $Paths.Scripts $Script

    if (Test-Path $ScriptPath) {

        & $ScriptPath

        Write-Host "Completed"

    }
    else {

        Write-Warning "$Script missing"

    }

    Write-Host ""

}


# ==========================================
# User Profile Selection
# ==========================================

Write-Host ""
Write-Host "====================================="
Write-Host " User Profile Selection"
Write-Host "====================================="
Write-Host ""


Write-Host "Searching for profiles..."
Write-Host ""


$Profiles = Get-CimInstance Win32_UserProfile |
Where-Object {

    $_.LocalPath -like "C:\Users\*" -and
    $_.Special -eq $false

}


$UserList = @()


foreach ($Profile in $Profiles) {

    $Username = Split-Path $Profile.LocalPath -Leaf

    $LastUse = if ($Profile.LastUseTime) {

        ([datetime]::FromFileTime($Profile.LastUseTime))

    }
    else {

        "Unknown"

    }


    $UserList += [PSCustomObject]@{

        Name     = $Username
        LastUsed = $LastUse

    }

}


Write-Host "Profiles found:"
Write-Host ""


for ($i = 0; $i -lt $UserList.Count; $i++) {

    Write-Host "$($i+1). $($UserList[$i].Name)    Last Used: $($UserList[$i].LastUsed)"

}


Write-Host ""
Write-Host "-------------------------------------"
Write-Host ""
Write-Host "A - Capture ALL users"
Write-Host "S - Select users"
Write-Host "Q - Quit"
Write-Host ""


$Choice = Read-Host "Choice"


$SelectedUsers = @()


switch ($Choice.ToUpper()) {

    "A" {

        $SelectedUsers = $UserList.Name

    }


    "S" {

        Write-Host ""
        Write-Host "Enter numbers separated by commas"
        Write-Host "Example: 1,3,5"
        Write-Host ""

        $Selection = Read-Host "Selection"


        foreach ($Number in ($Selection -split ",")) {

            $Index = ([int]$Number.Trim()) - 1


            if ($Index -ge 0 -and $Index -lt $UserList.Count) {

                $SelectedUsers += $UserList[$Index].Name

            }

        }

    }


    "Q" {

        Write-Host "Cancelled"
        exit

    }


    default {

        Write-Host "Invalid selection"
        exit

    }

}


Write-Host ""
Write-Host "Selected profiles:"
Write-Host ""


$SelectedUsers | ForEach-Object {

    Write-Host " - $_"

}


# --------------------------------------------------
# Save selection
# --------------------------------------------------

$SelectedUsersFile = Join-Path $JobFolder "SelectedUsers.txt"

$SelectedUsers | Set-Content `
    -Path $SelectedUsersFile `
    -Encoding UTF8


Write-Host ""
Write-Host "Saved:"
Write-Host $SelectedUsersFile


# ==========================================

Write-Host ""
Write-Host "====================================="
Write-Host " Inventory Complete"
Write-Host "====================================="
Write-Host ""

Write-Host "Reports saved to:"
Write-Host "$JobFolder\Reports"

Write-Host ""

Write-Host "Selected users saved to:"
Write-Host $SelectedUsersFile

Write-Host ""

Write-Host "CurrentJob.txt contains:"
Write-Host $RelativeJobPath -ForegroundColor Cyan

Write-Host ""
```
