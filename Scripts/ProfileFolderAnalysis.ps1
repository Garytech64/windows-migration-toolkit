
# ==========================================
# Profile Folder Analysis
# GaryTech Migration Toolkit
# ==========================================

Clear-Host

Write-Host "====================================="
Write-Host " Profile Folder Analysis"
Write-Host "====================================="
Write-Host ""


# --------------------------------------------------
# Load configuration
# --------------------------------------------------

. "$PSScriptRoot\..\Config\Config.ps1"


# --------------------------------------------------
# Load current migration job
#
# Supports both:
#   Jobs\Customer\Computer
#
# and older absolute paths.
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


# --------------------------------------------------
# Report folder
# --------------------------------------------------

$ReportFolder = Join-Path `
    $Global:MigrationJob `
    "Reports"


if (!(Test-Path $ReportFolder)) {

    New-Item `
        -Path $ReportFolder `
        -ItemType Directory `
        -Force | Out-Null

}


Write-Host "Migration Job:"
Write-Host $Global:MigrationJob -ForegroundColor Cyan

Write-Host ""

Write-Host "Report Folder:"
Write-Host $ReportFolder -ForegroundColor Cyan

Write-Host ""


# --------------------------------------------------
# Find user profiles
# --------------------------------------------------

$Profiles = Get-CimInstance Win32_UserProfile |
Where-Object {

    $_.LocalPath -like "C:\Users\*" -and
    $_.Special -eq $false

}


if ($Profiles.Count -eq 0) {

    Write-Host "No user profiles found." -ForegroundColor Yellow

    exit 0

}


# --------------------------------------------------
# Analyse profiles
# --------------------------------------------------

$Results = @()


foreach ($Profile in $Profiles) {

    $ProfilePath = $Profile.LocalPath

    $Username = Split-Path `
        $ProfilePath `
        -Leaf


    Write-Host ""
    Write-Host "Analysing:"
    Write-Host $ProfilePath -ForegroundColor Cyan


    # --------------------------------------------------
    # Standard folders
    # --------------------------------------------------

    $Folders = @(
        "Desktop",
        "Documents",
        "Downloads",
        "Pictures",
        "Videos",
        "Music",
        "Favorites"
    )


    foreach ($Folder in $Folders) {

        $FolderPath = Join-Path `
            $ProfilePath `
            $Folder


        if (Test-Path $FolderPath) {

            $Size = (
                Get-ChildItem `
                    $FolderPath `
                    -Recurse `
                    -File `
                    -ErrorAction SilentlyContinue |
                Measure-Object `
                    -Property Length `
                    -Sum
            ).Sum


            if ($null -eq $Size) {

                $Size = 0

            }


            $SizeGB = [math]::Round(
                $Size / 1GB,
                2
            )


            $Results += [PSCustomObject]@{

                User       = $Username
                Profile    = $ProfilePath
                Folder     = $Folder
                Path       = $FolderPath
                SizeGB     = $SizeGB

            }


            Write-Host "$Folder : $SizeGB GB"

        }

    }

}


# --------------------------------------------------
# Save report
# --------------------------------------------------

$ReportPath = Join-Path `
    $ReportFolder `
    "ProfileFolderAnalysis.csv"


$Results |
Export-Csv `
    -Path $ReportPath `
    -NoTypeInformation `
    -Encoding UTF8


# --------------------------------------------------
# Complete
# --------------------------------------------------

Write-Host ""
Write-Host "====================================="
Write-Host " Analysis Complete"
Write-Host "====================================="
Write-Host ""

Write-Host "Profile analysis report saved to:"
Write-Host $ReportPath

