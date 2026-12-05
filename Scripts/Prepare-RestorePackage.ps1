powershell id="3h7v2m"
# ==========================================
# Prepare Restore Package
# GaryTech Migration Toolkit
# ==========================================

Clear-Host

Write-Host "====================================="
Write-Host " Creating Portable Restore Package"
Write-Host "====================================="
Write-Host ""


# --------------------------------------------------
# Toolkit root
# --------------------------------------------------

$Root = Split-Path $PSScriptRoot -Parent


# --------------------------------------------------
# Restore package location
#
# Package is created beside the toolkit root.
#
# Example:
#
# G:\Migration
# G:\RestorePackage
# --------------------------------------------------

$Export = Join-Path `
    (Split-Path $Root -Parent) `
    "RestorePackage"


Write-Host "Toolkit Root:"
Write-Host $Root -ForegroundColor Cyan

Write-Host ""

Write-Host "Restore Package:"
Write-Host $Export -ForegroundColor Cyan

Write-Host ""


# --------------------------------------------------
# Read current migration job
#
# Supports:
#
#   Jobs\Customer\Computer
#
# and older absolute paths such as:
#
#   E:\Migration\Jobs\Customer\Computer
# --------------------------------------------------

$CurrentJobFile = Join-Path `
    $Root `
    "CurrentJob.txt"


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


# --------------------------------------------------
# Resolve relative or absolute job path
# --------------------------------------------------

if ([System.IO.Path]::IsPathRooted($JobReference)) {

    $Job = $JobReference

}
else {

    $Job = Join-Path `
        $Root `
        $JobReference

}


# --------------------------------------------------
# Verify job
# --------------------------------------------------

if (!(Test-Path $Job)) {

    Write-Host ""
    Write-Host "ERROR: Migration job not found." -ForegroundColor Red
    Write-Host ""
    Write-Host "CurrentJob reference:"
    Write-Host $JobReference -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Resolved path:"
    Write-Host $Job -ForegroundColor Yellow
    Write-Host ""

    exit 1

}


$JobName = Split-Path `
    $Job `
    -Leaf


Write-Host "Current Job:"
Write-Host $Job -ForegroundColor Green

Write-Host ""


# --------------------------------------------------
# Create package structure
#
# IMPORTANT:
# Do NOT delete the existing package.
# --------------------------------------------------

Write-Host "Checking RestorePackage structure..." -ForegroundColor Yellow


New-Item `
    -ItemType Directory `
    -Path $Export `
    -Force | Out-Null


$JobsFolder = Join-Path `
    $Export `
    "Jobs"


$JobDestination = Join-Path `
    $JobsFolder `
    $JobName


New-Item `
    -ItemType Directory `
    -Path $JobsFolder `
    -Force | Out-Null


New-Item `
    -ItemType Directory `
    -Path $JobDestination `
    -Force | Out-Null


# --------------------------------------------------
# Copy toolkit components
#
# These are relatively small compared with the
# MigrationStore.
# --------------------------------------------------

$Items = @(
    "Config",
    "Scripts",
    "USMT"
)


foreach ($Item in $Items) {

    $Source = Join-Path `
        $Root `
        $Item


    $Destination = Join-Path `
        $Export `
        $Item


    if (Test-Path $Source) {

        Write-Host ""
        Write-Host "Updating $Item..." -ForegroundColor Yellow


        Copy-Item `
            $Source `
            $Destination `
            -Recurse `
            -Force


        Write-Host "$Item updated." -ForegroundColor Green

    }
    else {

        Write-Warning "$Source not found."

    }

}


# --------------------------------------------------
# MigrationStore
#
# Robocopy is deliberately used here so that an
# existing package can be resumed.
#
# Identical files are skipped.
# Missing/different files are copied.
# The package is NOT deleted.
# --------------------------------------------------

$MigrationStoreSource = Join-Path `
    $Job `
    "MigrationStore"


$MigrationStoreDestination = Join-Path `
    $JobDestination `
    "MigrationStore"


if (!(Test-Path $MigrationStoreSource)) {

    Write-Error "MigrationStore not found:"
    Write-Host $MigrationStoreSource

    exit 1

}


Write-Host ""
Write-Host "====================================="
Write-Host " Updating MigrationStore"
Write-Host "====================================="
Write-Host ""

Write-Host "Source:"
Write-Host $MigrationStoreSource

Write-Host ""

Write-Host "Destination:"
Write-Host $MigrationStoreDestination

Write-Host ""

Write-Host "Existing files will be skipped." -ForegroundColor Cyan
Write-Host "Only missing or changed files will be copied." -ForegroundColor Cyan

Write-Host ""

New-Item `
    -ItemType Directory `
    -Path $MigrationStoreDestination `
    -Force | Out-Null


robocopy `
    $MigrationStoreSource `
    $MigrationStoreDestination `
    /E `
    /COPY:DAT `
    /R:2 `
    /W:2 `
    /XJ


$RobocopyExit = $LASTEXITCODE


if ($RobocopyExit -ge 8) {

    Write-Host ""
    Write-Host "MigrationStore update FAILED." -ForegroundColor Red
    Write-Host "Robocopy exit code: $RobocopyExit" -ForegroundColor Red

    exit 1

}


Write-Host ""
Write-Host "MigrationStore update completed." -ForegroundColor Green
Write-Host "Robocopy exit code: $RobocopyExit"


# --------------------------------------------------
# Copy SelectedUsers.txt
# --------------------------------------------------

$SelectedUsersSource = Join-Path `
    $Job `
    "SelectedUsers.txt"


$SelectedUsersDestination = Join-Path `
    $JobDestination `
    "SelectedUsers.txt"


if (Test-Path $SelectedUsersSource) {

    Write-Host ""
    Write-Host "Updating SelectedUsers.txt..." -ForegroundColor Yellow


    Copy-Item `
        $SelectedUsersSource `
        $SelectedUsersDestination `
        -Force


    Write-Host "SelectedUsers.txt updated." -ForegroundColor Green

}
else {

    Write-Warning "SelectedUsers.txt not found."

}


# --------------------------------------------------
# Create portable CurrentJob.txt
#
# The restore package always contains:
#
#   Jobs\<JobName>
#
# Therefore that is what is stored.
# --------------------------------------------------

$PortableJobPath = "Jobs\$JobName"


Write-Host ""
Write-Host "Creating portable CurrentJob.txt..." -ForegroundColor Yellow


Set-Content `
    -Path (Join-Path $Export "CurrentJob.txt") `
    -Value $PortableJobPath `
    -Encoding UTF8


Write-Host "CurrentJob.txt contains:"
Write-Host $PortableJobPath -ForegroundColor Cyan


# --------------------------------------------------
# Summary
# --------------------------------------------------

Write-Host ""
Write-Host "====================================="
Write-Host " Restore Package Updated"
Write-Host "====================================="
Write-Host ""


Write-Host "Package:"
Write-Host $Export -ForegroundColor Cyan


Write-Host ""

Write-Host "Portable Job:"
Write-Host $PortableJobPath -ForegroundColor Cyan


Write-Host ""

Write-Host "The existing MigrationStore was preserved."
Write-Host "Only missing or changed files were copied."


Write-Host ""
Write-Host "Calculating package size..." -ForegroundColor Yellow


$PackageSize = (
    Get-ChildItem `
        $Export `
        -Recurse `
        -File `
        -ErrorAction SilentlyContinue |
    Measure-Object `
        -Property Length `
        -Sum
).Sum


if ($PackageSize) {

    $PackageSizeGB = [math]::Round(
        $PackageSize / 1GB,
        2
    )


    Write-Host ""
    Write-Host "Package Size: $PackageSizeGB GB" -ForegroundColor Green

}


Write-Host ""
Write-Host "Package is ready for transfer."
Write-Host ""

